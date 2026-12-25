package com.group3.activity.service;

import com.group3.activity.common.BusinessException;
import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import com.group3.activity.entity.Review;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.ActivityMapper;
import com.group3.activity.mapper.RegistrationMapper;
import com.group3.activity.mapper.ReviewMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import javax.annotation.Resource;
import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 活动评价：仅审核通过且已签到、或活动已结束的学生可评价；
 * 一人一活动一条，重复提交为修改（upsert）。
 */
@Service
public class ReviewService {

    @Resource
    private ReviewMapper reviewMapper;
    @Resource
    private ActivityMapper activityMapper;
    @Resource
    private RegistrationMapper registrationMapper;

    public Map<String, Object> listByActivity(Integer activityId) {
        Map<String, Object> stats = reviewMapper.selectStats(activityId);
        List<Review> list = reviewMapper.selectByActivity(activityId);
        Map<String, Object> result = new HashMap<>();
        result.put("list", list);
        result.put("reviewCount", stats == null ? 0 : stats.getOrDefault("reviewCount", 0));
        Object avg = stats == null ? null : stats.get("avgRating");
        result.put("avgRating", avg == null ? 0 : avg);
        return result;
    }

    public Review myReview(Integer activityId, Integer userId) {
        return reviewMapper.selectByActivityAndUser(activityId, userId);
    }

    @Transactional
    public Review submit(Integer activityId, Integer rating, String content, User user) {
        if (rating == null || rating < 1 || rating > 5) {
            throw new BusinessException("评分需在 1~5 星之间");
        }
        String text = content == null ? "" : content.trim();
        if (text.length() > 500) {
            throw new BusinessException("评价内容不能超过 500 字");
        }

        Activity activity = activityMapper.selectById(activityId, null);
        if (activity == null) {
            throw new BusinessException("活动不存在");
        }

        Registration reg = registrationMapper.selectByActivityAndUser(activityId, user.getId());
        if (reg == null || !"APPROVED".equals(reg.getStatus())) {
            throw new BusinessException("仅审核通过的参与学生可以评价");
        }
        boolean attended = reg.getCheckedIn() != null && reg.getCheckedIn() == 1;
        boolean finished = activity.getEndTime() != null && activity.getEndTime().isBefore(LocalDateTime.now());
        if (!attended && !finished) {
            throw new BusinessException("活动结束或完成签到后才能评价");
        }

        Review review = new Review();
        review.setActivityId(activityId);
        review.setUserId(user.getId());
        review.setRegistrationId(reg.getId());
        review.setRating(rating);
        review.setContent(text);
        reviewMapper.upsert(review);
        return reviewMapper.selectByActivityAndUser(activityId, user.getId());
    }

    public void delete(Integer id) {
        Review review = reviewMapper.selectById(id);
        if (review == null) {
            throw new BusinessException("评价不存在");
        }
        reviewMapper.deleteById(id);
    }
}
