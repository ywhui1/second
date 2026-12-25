package com.group3.activity.service;

import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.ActivityMapper;
import com.group3.activity.mapper.RegistrationMapper;
import com.group3.activity.mapper.StatsMapper;
import org.springframework.stereotype.Service;

import javax.annotation.Resource;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 个性化推荐：分类偏好、分类热度、时间冲突过滤、新活动加权四项打分，
 * 每条推荐同时给出可解释的理由，避免「拍脑袋排序」。
 */
@Service
public class RecommendService {

    private static final double W_PREFERENCE = 2.0;
    private static final double W_HEAT = 2.0;
    private static final double W_NEW = 1.5;

    @Resource
    private ActivityMapper activityMapper;
    @Resource
    private RegistrationMapper registrationMapper;
    @Resource
    private StatsMapper statsMapper;

    public List<Map<String, Object>> recommend(User user, int limit) {
        LocalDateTime now = LocalDateTime.now();
        List<Activity> candidates = activityMapper.selectRecommendCandidates(now);

        // 1) 本人分类偏好：已报名（含候补）活动按分类计数
        Map<Integer, Integer> preference = new HashMap<>();
        for (Map<String, Object> row : activityMapper.selectUserCategoryInterest(user.getId())) {
            preference.put(toInt(row.get("categoryId")), toInt(row.get("cnt")));
        }

        // 2) 分类热度：近 30 天报名量，归一化后作为加权项
        Map<String, Integer> heatByName = new HashMap<>();
        int maxHeat = 0;
        for (Map<String, Object> row : statsMapper.categoryHeat()) {
            int v = toInt(row.get("value"));
            if (row.get("name") != null) {
                heatByName.put(row.get("name").toString(), v);
            }
            if (v > maxHeat) {
                maxHeat = v;
            }
        }

        // 3) 已报名活动集合（待审/通过/候补视为已占用时间）
        Set<Integer> registered = new HashSet<>();
        for (Registration r : registrationMapper.selectByUser(user.getId())) {
            if ("PENDING".equals(r.getStatus()) || "APPROVED".equals(r.getStatus()) || "WAITLIST".equals(r.getStatus())) {
                registered.add(r.getActivityId());
            }
        }
        List<Activity> active = registrationMapper.selectActiveActivitiesByUser(user.getId(), now);

        List<Map<String, Object>> scored = new ArrayList<>();
        for (Activity a : candidates) {
            if (registered.contains(a.getId())) {
                continue;
            }
            if (a.getRegisteredCount() != null && a.getCapacity() != null
                    && a.getRegisteredCount() >= a.getCapacity()) {
                continue;
            }
            // 冲突过滤：与已报活动时间重叠的活动不推荐
            if (isConflict(a, active)) {
                continue;
            }

            int pref = preference.containsKey(a.getCategoryId()) ? preference.get(a.getCategoryId()) : 0;
            int heat = a.getCategoryName() != null && heatByName.containsKey(a.getCategoryName())
                    ? heatByName.get(a.getCategoryName()) : 0;
            double heatNorm = maxHeat == 0 ? 0 : (double) heat / maxHeat;
            boolean fresh = a.getCreateTime() != null && a.getCreateTime().isAfter(now.minusDays(7));

            double score = Math.min(pref, 3) * W_PREFERENCE + heatNorm * W_HEAT + (fresh ? W_NEW : 0);

            List<String> reasons = new ArrayList<>();
            if (pref > 0) {
                reasons.add("你已报过 " + pref + " 场" + nvl(a.getCategoryName()) + "活动");
            }
            if (heatNorm >= 0.6) {
                reasons.add("近 30 天该分类报名 " + heat + " 人次，热度靠前");
            }
            if (fresh) {
                reasons.add("近 7 天新上线");
            }
            if (reasons.isEmpty()) {
                reasons.add("时间与已报活动不冲突");
            }

            Map<String, Object> item = new LinkedHashMap<>();
            item.put("activity", a);
            item.put("score", Math.round(score * 100) / 100.0);
            item.put("reason", String.join(" · ", reasons));
            item.put("conflictFree", true);
            scored.add(item);
        }

        scored.sort((x, y) -> Double.compare((Double) y.get("score"), (Double) x.get("score")));
        if (limit > 0 && scored.size() > limit) {
            return new ArrayList<>(scored.subList(0, limit));
        }
        return scored;
    }

    private boolean isConflict(Activity target, List<Activity> active) {
        if (target.getStartTime() == null || target.getEndTime() == null) {
            return false;
        }
        for (Activity a : active) {
            if (a.getStartTime() == null || a.getEndTime() == null) {
                continue;
            }
            if (a.getStartTime().isBefore(target.getEndTime()) && target.getStartTime().isBefore(a.getEndTime())) {
                return true;
            }
        }
        return false;
    }

    private int toInt(Object o) {
        if (o == null) return 0;
        if (o instanceof Number) return ((Number) o).intValue();
        return Integer.parseInt(o.toString());
    }

    private String nvl(String s) { return s == null ? "" : s; }
}
