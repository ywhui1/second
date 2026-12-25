package com.group3.activity.service;

import com.group3.activity.mapper.ActivityMapper;
import com.group3.activity.mapper.StatsMapper;
import org.springframework.stereotype.Service;

import javax.annotation.Resource;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class StatsService {

    @Resource
    private StatsMapper statsMapper;
    @Resource
    private ActivityMapper activityMapper;

    public Map<String, Object> overview() {
        return statsMapper.overview();
    }

    public List<Map<String, Object>> categoryDistribution() {
        return statsMapper.categoryDistribution();
    }

    public List<Map<String, Object>> monthlyRegistrations() {
        return statsMapper.monthlyRegistrations();
    }

    public List<?> activityRank(int limit) {
        return activityMapper.selectRank(limit);
    }

    public List<Map<String, Object>> categoryHeat() {
        return statsMapper.categoryHeat();
    }

    /**
     * 运营漏斗：曝光 → 报名 → 通过 → 到场，并给出各段转化率与自动结论，
     * 让看板从「展示数字」变成「给出运营判断」。
     */
    public Map<String, Object> funnel() {
        Map<String, Object> raw = statsMapper.funnel();
        long exposure = toLong(raw.get("exposure"));
        long signups = toLong(raw.get("signups"));
        long approved = toLong(raw.get("approved"));
        long attended = toLong(raw.get("attended"));

        Map<String, Object> result = new LinkedHashMap<>(raw);
        result.put("signupRate", rate(signups, exposure));
        result.put("approveRate", rate(approved, signups));
        result.put("attendRate", rate(attended, approved));

        List<Map<String, Object>> stages = new ArrayList<>();
        stages.add(stage("曝光", exposure));
        stages.add(stage("报名", signups));
        stages.add(stage("通过", approved));
        stages.add(stage("到场", attended));
        result.put("stages", stages);
        result.put("conclusion", conclusion(exposure, signups, approved, attended));
        return result;
    }

    public Map<String, Object> activitySummary(Integer activityId) {
        Map<String, Object> summary = statsMapper.activitySummary(activityId);
        if (summary == null) {
            return null;
        }
        long approved = toLong(summary.get("approved"));
        long attended = toLong(summary.get("attended"));
        summary.put("attendRate", rate(attended, approved));
        return summary;
    }

    private Map<String, Object> stage(String name, long value) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("name", name);
        m.put("value", value);
        return m;
    }

    private double rate(long part, long total) {
        if (total <= 0) {
            return 0;
        }
        return Math.round((double) part / total * 1000) / 10.0;
    }

    private String conclusion(long exposure, long signups, long approved, long attended) {
        String base = "曝光 " + exposure + " 次，报名 " + signups + " 人次，转化率 " + rate(signups, exposure) + "%；"
                + "其中通过 " + approved + " 人，到场 " + attended + " 人，到场率 " + rate(attended, approved) + "%。";
        if (signups > 0 && rate(approved, signups) < 60) {
            return base + "审核通过率偏低，建议清理积压的待审核报名，避免学生流失。";
        }
        if (approved > 0 && rate(attended, approved) < 60) {
            return base + "通过后到场率偏低，建议在活动前一天推送签到提醒，并对缺席记录计入信用分。";
        }
        if (rate(signups, exposure) < 3) {
            return base + "曝光到报名的转化偏低，建议在首页推荐位与列表卡片加强活动亮点描述。";
        }
        return base + "各环节衔接正常，可继续观察候补队列消化速度。";
    }

    private long toLong(Object o) {
        if (o == null) return 0;
        if (o instanceof Number) return ((Number) o).longValue();
        return Long.parseLong(o.toString());
    }
}
