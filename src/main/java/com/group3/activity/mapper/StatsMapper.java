package com.group3.activity.mapper;

import org.apache.ibatis.annotations.Param;

import java.util.List;
import java.util.Map;

public interface StatsMapper {
    Map<String, Object> overview();

    List<Map<String, Object>> categoryDistribution();

    List<Map<String, Object>> monthlyRegistrations();

    /** 运营漏斗：曝光 → 报名 → 通过 → 到场 */
    Map<String, Object> funnel();

    /** 近 30 天各分类报名热度 */
    List<Map<String, Object>> categoryHeat();

    /** 单场活动的报名/通过/候补/到场概览 */
    Map<String, Object> activitySummary(@Param("activityId") Integer activityId);
}
