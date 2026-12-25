package com.group3.activity.schedule;

import com.group3.activity.entity.Activity;
import com.group3.activity.mapper.ActivityMapper;
import com.group3.activity.mapper.RegistrationMapper;
import com.group3.activity.service.NoticeService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

/**
 * 活动自动化定时任务：
 * 1) 活动开始前 30 分钟向审核通过的学生推送提醒（start_reminded 幂等，只发一次）；
 * 2) 每小时把已过结束时间但仍为“招募中”的活动自动结项。
 */
@Component
public class ActivityScheduleTasks {

    private static final Logger log = LoggerFactory.getLogger(ActivityScheduleTasks.class);
    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("MM-dd HH:mm");

    @Resource
    private ActivityMapper activityMapper;
    @Resource
    private RegistrationMapper registrationMapper;
    @Resource
    private NoticeService noticeService;

    /** 每 5 分钟扫描一次未来 30 分钟内开始的活动 */
    @Scheduled(cron = "0 0/5 * * * *")
    public void sendStartReminders() {
        LocalDateTime now = LocalDateTime.now();
        List<Activity> candidates = activityMapper.selectStartRemindCandidates(now, now.plusMinutes(30));
        for (Activity activity : candidates) {
            try {
                List<Integer> userIds = registrationMapper.selectApprovedUserIds(activity.getId());
                String timeText = activity.getStartTime() == null ? "" : activity.getStartTime().format(FMT);
                for (Integer userId : userIds) {
                    noticeService.push(userId, "REMIND", "活动即将开始",
                            "你报名的「" + activity.getTitle() + "」将于 " + timeText
                                    + " 开始，请提前 10 分钟到场签到。");
                }
                // 条件更新保证多实例/重复扫描下也只标记一次
                activityMapper.markStartReminded(activity.getId());
                log.info("活动[{}]开始提醒已发送给 {} 名学生", activity.getId(), userIds.size());
            } catch (Exception e) {
                log.error("活动[{}]开始提醒发送失败: {}", activity.getId(), e.getMessage(), e);
            }
        }
    }

    /** 每小时第 5 分钟自动结束过期活动 */
    @Scheduled(cron = "0 5 * * * *")
    public void autoCloseEndedActivities() {
        int closed = activityMapper.closeEndedActivities(LocalDateTime.now());
        if (closed > 0) {
            log.info("自动结项过期活动 {} 个", closed);
        }
    }
}
