package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.ActivityMapper;
import com.group3.activity.service.ExportService;
import com.group3.activity.service.LogService;
import com.group3.activity.service.RegistrationService;
import com.group3.activity.ws.AdminEventBroadcaster;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class RegistrationController {

    @Resource
    private RegistrationService registrationService;
    @Resource
    private LogService logService;
    @Resource
    private ExportService exportService;
    @Resource
    private AdminEventBroadcaster adminEvents;
    @Resource
    private ActivityMapper activityMapper;

    @PostMapping("/activities/{activityId}/register")
    public Result<Map<String, Object>> register(@PathVariable Integer activityId, HttpSession session,
                                                HttpServletRequest request) {
        User user = requireLogin(session);
        Map<String, Object> result = registrationService.register(activityId, user);
        logService.save(user, "报名管理", "活动报名", request.getRequestURI(), "activityId=" + activityId,
                        request.getRemoteAddr(), "成功");
        Object status = result == null ? null : result.get("status");
        adminEvents.emit("REG", "新报名提醒",
                displayName(user) + " 报名了《" + activityTitle(activityId) + "》"
                        + ("WAITLIST".equals(String.valueOf(status)) ? "（名额已满，进入候补）" : ""));
        return Result.ok(result);
    }

    @DeleteMapping("/registrations/{id}/cancel")
    public Result<Void> cancel(@PathVariable Integer id, HttpSession session) {
        User user = requireLogin(session);
        registrationService.cancel(id, user);
        return Result.ok();
    }

    @PutMapping("/registrations/{id}/review")
    public Result<Map<String, Object>> review(@PathVariable Integer id, @RequestBody Map<String, Object> body,
                                              HttpSession session, HttpServletRequest request) {
        User admin = requireAdmin(session);
        boolean approved = Boolean.TRUE.equals(body.get("approved"));
        String remark = (String) body.get("remark");
        Map<String, Object> result = registrationService.review(id, approved, admin, remark);
        logService.save(admin, "报名审核", approved ? "审核通过" : "审核驳回",
                        request.getRequestURI(), "registrationId=" + id, request.getRemoteAddr(), "成功");
        adminEvents.emit(approved ? "OK" : "NO", approved ? "审核通过" : "审核驳回",
                "报名记录 #" + id + " 已" + (approved ? "审核通过" : "驳回"));
        return Result.ok(result);
    }

    /** 批量审核：逐条复用单条审核事务（行锁/容量校验/候补递补/通知），单条失败不影响其余 */
    @PutMapping("/admin/registrations/batch-review")
    public Result<Map<String, Object>> batchReview(@RequestBody Map<String, Object> body,
                                                   HttpSession session, HttpServletRequest request) {
        User admin = requireAdmin(session);
        boolean approved = Boolean.TRUE.equals(body.get("approved"));
        String remark = (String) body.get("remark");
        Object idsObj = body.get("ids");
        List<?> rawIds = idsObj instanceof List ? (List<?>) idsObj : Collections.emptyList();

        int successCount = 0;
        List<Map<String, Object>> failures = new ArrayList<>();
        for (Object item : rawIds) {
            if (item == null) {
                continue;
            }
            Integer rid;
            try {
                rid = Integer.valueOf(item.toString());
            } catch (NumberFormatException e) {
                continue;
            }
            try {
                registrationService.review(rid, approved, admin, remark);
                successCount++;
            } catch (Exception ex) {
                Map<String, Object> fail = new HashMap<>();
                fail.put("id", rid);
                fail.put("message", ex.getMessage());
                failures.add(fail);
            }
        }
        logService.save(admin, "报名审核", approved ? "批量通过" : "批量驳回",
                request.getRequestURI(), "count=" + successCount + ",fail=" + failures.size(),
                request.getRemoteAddr(), "成功");
        adminEvents.emit(approved ? "OK" : "NO", "批量审核完成",
                "本次批量" + (approved ? "通过" : "驳回") + " " + successCount + " 条"
                        + (failures.isEmpty() ? "" : "，" + failures.size() + " 条因容量或状态限制未处理"));

        Map<String, Object> data = new HashMap<>();
        data.put("successCount", successCount);
        data.put("failCount", failures.size());
        data.put("failures", failures);
        return Result.ok(data);
    }

    /** 签到核销：活动当天由管理员对已通过学生逐个核销 */
    @PutMapping("/registrations/{id}/checkin")
    public Result<Void> checkin(@PathVariable Integer id, HttpSession session, HttpServletRequest request) {
        User admin = requireAdmin(session);
        registrationService.checkin(id, admin);
        logService.save(admin, "报名审核", "签到核销", request.getRequestURI(), "registrationId=" + id,
                        request.getRemoteAddr(), "成功");
        adminEvents.emit("CI", "签到核销", "报名记录 #" + id + " 已完成现场签到");
        return Result.ok();
    }

    /** 导出某活动的报名名单与签到记录（xlsx，双工作表） */
    @GetMapping("/admin/activities/{id}/export")
    // 实际完整路径为 /api/admin/activities/{id}/export（类上已有 /api 前缀）
    public void exportRegistrations(@PathVariable Integer id, HttpSession session,
                                    HttpServletResponse response) throws IOException {
        requireAdmin(session);
        byte[] bytes = exportService.exportRegistrationWorkbook(id);
        String fileName = URLEncoder.encode("活动" + id + "_报名签到表.xlsx", StandardCharsets.UTF_8.name())
                .replace("+", "%20");
        response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        response.setHeader("Content-Disposition", "attachment; filename*=UTF-8''" + fileName);
        response.setContentLength(bytes.length);
        response.getOutputStream().write(bytes);
        response.getOutputStream().flush();
    }

    @GetMapping("/my/registrations")
    public Result<List<Registration>> myRegistrations(HttpSession session) {
        User user = requireLogin(session);
        return Result.ok(registrationService.myRegistrations(user.getId()));
    }

    private User requireLogin(HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) {
            throw new BusinessException(401, "未登录");
        }
        return user;
    }

    private User requireAdmin(HttpSession session) {
        User user = requireLogin(session);
        if (!"ADMIN".equals(user.getRole())) {
            throw new BusinessException(403, "无管理员权限");
        }
        return user;
    }

    private String displayName(User user) {
        if (user == null) {
            return "学生";
        }
        String name = user.getRealName();
        return (name == null || name.trim().isEmpty()) ? user.getUsername() : name;
    }

    private String activityTitle(Integer activityId) {
        try {
            Activity activity = activityMapper.selectById(activityId, null);
            if (activity != null && activity.getTitle() != null) {
                return activity.getTitle();
            }
        } catch (Exception ignored) {
            // 仅用于广播文案，查询失败时降级为编号
        }
        return "活动#" + activityId;
    }
}
