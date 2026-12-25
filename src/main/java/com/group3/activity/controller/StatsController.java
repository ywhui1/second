package com.group3.activity.controller;

import com.group3.activity.common.Result;
import com.group3.activity.service.StatsService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.annotation.Resource;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/stats")
public class StatsController {

    @Resource
    private StatsService statsService;

    @GetMapping("/overview")
    public Result<Map<String, Object>> overview() {
        return Result.ok(statsService.overview());
    }

    @GetMapping("/category")
    public Result<List<Map<String, Object>>> category() {
        return Result.ok(statsService.categoryDistribution());
    }

    @GetMapping("/monthly")
    public Result<List<Map<String, Object>>> monthly() {
        return Result.ok(statsService.monthlyRegistrations());
    }

    @GetMapping("/rank")
    public Result<List<?>> rank() {
        return Result.ok(statsService.activityRank(10));
    }

    /** 运营漏斗：曝光 → 报名 → 通过 → 到场，含转化率与自动结论 */
    @GetMapping("/funnel")
    public Result<Map<String, Object>> funnel() {
        return Result.ok(statsService.funnel());
    }

    /** 近 30 天分类热度，推荐权重的数据来源之一 */
    @GetMapping("/heat")
    public Result<List<Map<String, Object>>> heat() {
        return Result.ok(statsService.categoryHeat());
    }

    /** 单场活动的报名/通过/候补/到场概览，用于报名审核页 */
    @GetMapping("/activities/{activityId}")
    public Result<Map<String, Object>> activitySummary(@PathVariable Integer activityId) {
        return Result.ok(statsService.activitySummary(activityId));
    }
}
