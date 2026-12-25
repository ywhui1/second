package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.Registration;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.UserMapper;
import com.group3.activity.service.RegistrationService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.annotation.Resource;
import javax.servlet.http.HttpSession;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 学生个人参与画像：基于本人报名/签到/评价记录实时聚合，
 * 输出参与次数、签到率、累计活动时长、分类偏好与状态分布。
 */
@RestController
@RequestMapping("/api")
public class ProfileController {

    @Resource
    private RegistrationService registrationService;
    @Resource
    private UserMapper userMapper;

    @GetMapping("/my/profile")
    public Result<Map<String, Object>> profile(HttpSession session) {
        User sessionUser = (User) session.getAttribute("currentUser");
        if (sessionUser == null) {
            throw new BusinessException(401, "未登录");
        }
        User user = userMapper.selectById(sessionUser.getId());
        Integer creditScore = user != null && user.getCreditScore() != null
                ? user.getCreditScore() : sessionUser.getCreditScore();

        List<Registration> list = registrationService.myRegistrations(sessionUser.getId());

        int total = list.size();
        int approved = 0;
        int checkin = 0;
        int reviewed = 0;
        long totalMinutes = 0;
        Map<String, Long> categoryCount = new LinkedHashMap<>();
        Map<String, Long> statusCount = new LinkedHashMap<>();

        for (Registration r : list) {
            String status = r.getStatus() == null ? "UNKNOWN" : r.getStatus();
            statusCount.merge(status, 1L, Long::sum);

            boolean isApproved = "APPROVED".equals(status);
            if (isApproved) {
                approved++;
                String category = r.getCategoryName() == null || r.getCategoryName().trim().isEmpty()
                        ? "未分类" : r.getCategoryName();
                categoryCount.merge(category, 1L, Long::sum);

                if (r.getStartTime() != null && r.getEndTime() != null
                        && r.getEndTime().isAfter(r.getStartTime())) {
                    totalMinutes += Duration.between(r.getStartTime(), r.getEndTime()).toMinutes();
                }
            }
            if (r.getCheckedIn() != null && r.getCheckedIn() == 1) {
                checkin++;
            }
            if (r.getReviewed() != null && r.getReviewed() == 1) {
                reviewed++;
            }
        }

        int checkinRate = approved > 0 ? (int) Math.round(checkin * 100.0 / approved) : 0;
        long totalHours = Math.round(totalMinutes / 60.0);

        List<Map<String, Object>> categoryDist = categoryCount.entrySet().stream()
                .sorted(Map.Entry.<String, Long>comparingByValue(Comparator.reverseOrder()))
                .map(e -> {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("name", e.getKey());
                    m.put("value", e.getValue());
                    return m;
                })
                .collect(Collectors.toList());

        String[][] statusMeta = {
                {"PENDING", "待审核"}, {"APPROVED", "已通过"}, {"WAITLIST", "候补中"},
                {"REJECTED", "已驳回"}, {"CANCELED", "已取消"}
        };
        List<Map<String, Object>> statusDist = new ArrayList<>();
        for (String[] sm : statusMeta) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("name", sm[1]);
            m.put("key", sm[0]);
            m.put("value", statusCount.getOrDefault(sm[0], 0L));
            statusDist.add(m);
        }

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("creditScore", creditScore == null ? 100 : creditScore);
        data.put("totalCount", total);
        data.put("approvedCount", approved);
        data.put("checkinCount", checkin);
        data.put("reviewCount", reviewed);
        data.put("checkinRate", checkinRate);
        data.put("totalHours", totalHours);
        data.put("categoryDist", categoryDist);
        data.put("statusDist", statusDist);
        return Result.ok(data);
    }
}
