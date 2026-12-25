package com.group3.activity.service;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.PageResult;
import com.group3.activity.entity.Activity;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.ActivityMapper;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import javax.annotation.Resource;
import java.util.List;

@Service
public class ActivityService {

    @Resource
    private ActivityMapper activityMapper;

    public PageResult<Activity> page(String keyword, Integer categoryId, String status, int page, int size) {
        if (page < 1) page = 1;
        if (size < 1 || size > 50) size = 10;
        int offset = (page - 1) * size;
        List<Activity> list = activityMapper.selectPage(keyword, categoryId, status, offset, size);
        long total = activityMapper.countPage(keyword, categoryId, status);
        return new PageResult<>(list, total, page, size);
    }

    public Activity detail(Integer id, Integer userId) {
        Activity activity = activityMapper.selectById(id, userId);
        if (activity == null) {
            throw new BusinessException("活动不存在或已删除");
        }
        // 曝光量 +1：作为运营漏斗第一段的真实数据来源
        activityMapper.incrementViewCount(id);
        activity.setViewCount((activity.getViewCount() == null ? 0 : activity.getViewCount()) + 1);
        return activity;
    }

    public void create(Activity activity, User operator) {
        validate(activity);
        activity.setStatus("PUBLISHED");
        activity.setCreatorId(operator.getId());
        activityMapper.insert(activity);
    }

    public void update(Activity activity) {
        validate(activity);
        Activity exist = activityMapper.selectById(activity.getId(), null);
        if (exist == null) {
            throw new BusinessException("活动不存在");
        }
        // 编辑表单不回传状态与创建人，保留原值，避免置空导致非空约束报错
        if (activity.getStatus() == null) {
            activity.setStatus(exist.getStatus());
        }
        if (activity.getCreatorId() == null) {
            activity.setCreatorId(exist.getCreatorId());
        }
        activityMapper.update(activity);
    }

    public void delete(Integer id) {
        activityMapper.deleteById(id);
    }

    public List<Activity> rank(int limit) {
        return activityMapper.selectRank(limit);
    }

    private void validate(Activity activity) {
        if (!StringUtils.hasText(activity.getTitle())) {
            throw new BusinessException("活动标题不能为空");
        }
        if (activity.getCategoryId() == null) {
            throw new BusinessException("请选择活动分类");
        }
        if (activity.getCapacity() == null || activity.getCapacity() < 1) {
            throw new BusinessException("活动名额必须大于 0");
        }
        if (activity.getStartTime() == null || activity.getEndTime() == null) {
            throw new BusinessException("请填写活动开始与结束时间");
        }
    }
}
