package com.group3.activity.service;

import com.group3.activity.common.BusinessException;
import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.ActivityMapper;
import com.group3.activity.mapper.RegistrationMapper;
import com.group3.activity.mapper.UserMapper;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import javax.annotation.Resource;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 报名业务：时间冲突检测、满员候补队列、候补自动递补、签到核销与信用分联动。
 * 从「只做增删改查」升级为带状态机与事件触发的参与决策逻辑。
 */
@Service
public class RegistrationService {

    private static final DateTimeFormatter FMT_DATE = DateTimeFormatter.ofPattern("MM-dd HH:mm");
    private static final DateTimeFormatter FMT_TIME = DateTimeFormatter.ofPattern("HH:mm");

    @Resource
    private RegistrationMapper registrationMapper;
    @Resource
    private ActivityMapper activityMapper;
    @Resource
    private UserMapper userMapper;
    @Resource
    private NoticeService noticeService;

    /**
     * 学生报名。
     * 1) 校验活动状态、截止时间与重复报名；
     * 2) 冲突检测：与本人已报名且未结束的活动时间重叠则拒绝，并回传冲突活动；
     * 3) 名额已满时不直接失败，而是进入候补队列并分配排队序号。
     */
    @Transactional
    public Map<String, Object> register(Integer activityId, User user) {
        Activity activity = activityMapper.selectById(activityId, user.getId());
        if (activity == null) {
            throw new BusinessException("活动不存在");
        }
        if (!"PUBLISHED".equals(activity.getStatus())) {
            throw new BusinessException("该活动已结束或取消，无法报名");
        }
        LocalDateTime now = LocalDateTime.now();
        if (activity.getStartTime() != null && activity.getStartTime().isBefore(now)) {
            throw new BusinessException("活动已开始，无法报名");
        }
        if (activity.getSignupDeadline() != null && now.isAfter(activity.getSignupDeadline())) {
            throw new BusinessException("报名截止时间已过");
        }

        Registration exist = registrationMapper.selectByActivityAndUser(activityId, user.getId());
        if (exist != null && "WAITLIST".equals(exist.getStatus())) {
            throw new BusinessException("你已在候补队列第 " + exist.getQueueNo() + " 位，无需重复报名");
        }
        if (exist != null && !"CANCELED".equals(exist.getStatus()) && !"REJECTED".equals(exist.getStatus())) {
            throw new BusinessException("您已报名该活动，请勿重复操作");
        }

        // 冲突检测：已报名（待审/通过/候补）且尚未结束的活动
        List<Activity> conflicts = findConflicts(activity, user.getId(), now);
        if (!conflicts.isEmpty()) {
            Activity c = conflicts.get(0);
            throw new BusinessException(409, "时间冲突：你已报名「" + c.getTitle() + "」（"
                    + c.getStartTime().format(FMT_DATE) + "–" + c.getEndTime().format(FMT_TIME) + "），与本活动时间重叠");
        }

        int approved = registrationMapper.countApprovedByActivity(activityId);
        boolean full = approved >= activity.getCapacity();

        Registration registration = new Registration();
        registration.setActivityId(activityId);
        registration.setUserId(user.getId());
        registration.setApplyTime(now);
        registration.setStatus(full ? "WAITLIST" : "PENDING");
        int queueNo = full ? registrationMapper.nextQueueNo(activityId) : 0;
        registration.setQueueNo(full ? queueNo : null);
        registration.setCheckedIn(0);
        registration.setCreditDelta(0);
        registration.setRemark(full ? "名额已满，进入候补队列（第" + queueNo + "位）" : null);

        if (exist != null) {
            registration.setId(exist.getId());
            registration.setReviewTime(null);
            registration.setReviewerId(null);
            if (!full) {
                registration.setRemark(null);
            }
            registrationMapper.updateStatus(registration);
        } else {
            try {
                registrationMapper.insert(registration);
            } catch (DuplicateKeyException dup) {
                // uk_activity_user 唯一约束兜底并发重复报名（两个请求同时通过“先查后插”）
                throw new BusinessException("您已报名该活动，请勿重复操作");
            }
        }

        Map<String, Object> result = new HashMap<>();
        result.put("status", registration.getStatus());
        if (full) {
            result.put("queueNo", registration.getQueueNo());
            result.put("message", "名额已满，已进入候补队列第 " + registration.getQueueNo()
                    + " 位，有人退出时系统会自动递补并通知你");
        } else {
            result.put("message", "报名成功，等待管理员审核");
        }
        return result;
    }

    /** 冲突检测：返回与新活动时间区间重叠、且本人仍有效的已报活动 */
    public List<Activity> findConflicts(Activity target, Integer userId, LocalDateTime now) {
        List<Activity> mine = registrationMapper.selectActiveActivitiesByUser(userId, now);
        List<Activity> conflicts = new ArrayList<>();
        if (target.getStartTime() == null || target.getEndTime() == null) {
            return conflicts;
        }
        for (Activity a : mine) {
            if (a.getId().equals(target.getId())) {
                continue;
            }
            if (a.getStartTime() == null || a.getEndTime() == null) {
                continue;
            }
            if (a.getStartTime().isBefore(target.getEndTime()) && target.getStartTime().isBefore(a.getEndTime())) {
                conflicts.add(a);
            }
        }
        return conflicts;
    }

    /** 查询某活动对当前用户是否存在时间冲突，供前端报名前提示 */
    public List<Activity> conflictsForActivity(Integer activityId, User user) {
        Activity target = activityMapper.selectById(activityId, user.getId());
        if (target == null) {
            throw new BusinessException("活动不存在");
        }
        return findConflicts(target, user.getId(), LocalDateTime.now());
    }

    /**
     * 学生取消报名。
     * 待审核取消无代价；已通过取消扣 1 分信用分，并触发候补队首自动递补；候补取消直接退出队列。
     */
    @Transactional
    public void cancel(Integer registrationId, User user) {
        Registration registration = registrationMapper.selectById(registrationId);
        if (registration == null || !registration.getUserId().equals(user.getId())) {
            throw new BusinessException("报名记录不存在或无权操作");
        }
        String status = registration.getStatus();
        if (!"PENDING".equals(status) && !"APPROVED".equals(status) && !"WAITLIST".equals(status)) {
            throw new BusinessException("当前状态不可取消");
        }
        boolean wasApproved = "APPROVED".equals(status);
        registration.setStatus("CANCELED");
        registration.setReviewTime(LocalDateTime.now());
        registration.setQueueNo(null);
        registration.setCheckedIn(0);
        registration.setRemark(wasApproved ? "已通过后取消，信用分 -1" : "本人取消报名");
        if (wasApproved) {
            int delta = registration.getCreditDelta() == null ? -1 : registration.getCreditDelta() - 1;
            registration.setCreditDelta(delta);
            userMapper.updateCredit(user.getId(), -1);
        } else {
            registration.setCreditDelta(0);
        }
        registrationMapper.updateStatus(registration);

        if (wasApproved) {
            noticeService.push(user.getId(), "SYSTEM", "取消报名成功",
                    "你已取消「" + registration.getActivityTitle() + "」的报名，信用分 -1，名额已释放给候补队列。");
            promoteWaitlist(registration.getActivityId(), null);
        }
    }

    /**
     * 管理员审核。
     * 通过时若名额已满，不直接报错，而是自动转入候补队列并通知学生；驳回释放的名额同样触发递补。
     */
    @Transactional
    public Map<String, Object> review(Integer registrationId, boolean approved, User reviewer, String remark) {
        Registration registration = registrationMapper.selectById(registrationId);
        if (registration == null) {
            throw new BusinessException("报名记录不存在");
        }
        if (!"PENDING".equals(registration.getStatus())) {
            throw new BusinessException("该报名已处理，请勿重复审核");
        }
        // 锁定活动行：并发审核时容量判断串行执行，防止多名管理员同时通过导致超卖
        Activity activity = activityMapper.selectForUpdate(registration.getActivityId());
        Map<String, Object> result = new HashMap<>();

        if (approved && activity != null
                && registrationMapper.countApprovedByActivity(activity.getId()) >= activity.getCapacity()) {
            int queueNo = registrationMapper.nextQueueNo(activity.getId());
            registration.setStatus("WAITLIST");
            registration.setQueueNo(queueNo);
            registration.setCheckedIn(0);
            registration.setCreditDelta(0);
            registration.setReviewTime(LocalDateTime.now());
            registration.setReviewerId(reviewer.getId());
            registration.setRemark("名额已满，转入候补队列（第" + queueNo + "位）");
            registrationMapper.updateStatus(registration);
            noticeService.push(registration.getUserId(), "WAITLIST", "已转入候补队列",
                    "「" + registration.getActivityTitle() + "」名额已满，你已进入候补队列第 " + queueNo + " 位。");
            result.put("status", "WAITLIST");
            result.put("queueNo", queueNo);
            result.put("message", "名额已满，已自动转入候补队列第 " + queueNo + " 位");
            return result;
        }

        registration.setStatus(approved ? "APPROVED" : "REJECTED");
        registration.setQueueNo(null);
        registration.setCheckedIn(0);
        registration.setCreditDelta(0);
        registration.setReviewTime(LocalDateTime.now());
        registration.setReviewerId(reviewer.getId());
        registration.setRemark(remark);
        registrationMapper.updateStatus(registration);

        noticeService.push(registration.getUserId(), "REVIEW", approved ? "报名审核通过" : "报名审核未通过",
                "「" + registration.getActivityTitle() + "」" + (approved ? "已通过审核，请按时到场签到。" : "未通过审核：" + (remark == null ? "不符合报名要求" : remark)));

        if (!approved) {
            promoteWaitlist(registration.getActivityId(), reviewer);
        }
        result.put("status", registration.getStatus());
        result.put("message", approved ? "审核通过" : "已驳回");
        return result;
    }

    /** 签到核销：仅已通过且未签到的报名可签到，签到加 1 分信用分 */
    @Transactional
    public void checkin(Integer registrationId, User admin) {
        Registration registration = registrationMapper.selectById(registrationId);
        if (registration == null) {
            throw new BusinessException("报名记录不存在");
        }
        if (!"APPROVED".equals(registration.getStatus())) {
            throw new BusinessException("仅审核通过的报名可以签到");
        }
        if (registration.getCheckedIn() != null && registration.getCheckedIn() == 1) {
            throw new BusinessException("该学生已签到，请勿重复操作");
        }
        registrationMapper.markCheckedIn(registrationId);
        userMapper.updateCredit(registration.getUserId(), 1);
        noticeService.push(registration.getUserId(), "CHECKIN", "签到成功",
                "你已签到「" + registration.getActivityTitle() + "」，信用分 +1。");
    }

    /**
     * 候补自动递补：取消或驳回释放名额后，把队首候补转为已通过并通知本人。
     * 由事件触发，不是人工审核动作。
     */
    private void promoteWaitlist(Integer activityId, User reviewer) {
        // 与审核/取消共用同一把活动行锁，保证“查名额→递补”是原子操作，不会重复递补或超员
        Activity locked = activityMapper.selectForUpdate(activityId);
        if (locked == null) {
            return;
        }
        Registration first = registrationMapper.selectFirstWaitlist(activityId);
        if (first == null) {
            return;
        }
        if (registrationMapper.countApprovedByActivity(activityId) >= locked.getCapacity()) {
            return;
        }
        registrationMapper.promoteWaitlist(first.getId(), reviewer == null ? null : reviewer.getId(),
                LocalDateTime.now(), "候补自动递补");
        noticeService.push(first.getUserId(), "WAITLIST", "候补递补成功",
                "「" + first.getActivityTitle() + "」出现空余名额，你已从候补第 " + first.getQueueNo()
                        + " 位自动递补为已通过，请按时到场。");
    }

    public List<Registration> myRegistrations(Integer userId) {
        return registrationMapper.selectByUser(userId);
    }

    public List<Registration> listByActivity(Integer activityId, String status) {
        return registrationMapper.selectByActivity(activityId, status);
    }
}
