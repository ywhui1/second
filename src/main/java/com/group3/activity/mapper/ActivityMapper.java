package com.group3.activity.mapper;

import com.group3.activity.entity.Activity;
import org.apache.ibatis.annotations.Param;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

public interface ActivityMapper {
    List<Activity> selectPage(@Param("keyword") String keyword,
                              @Param("categoryId") Integer categoryId,
                              @Param("status") String status,
                              @Param("offset") int offset,
                              @Param("size") int size);

    long countPage(@Param("keyword") String keyword,
                   @Param("categoryId") Integer categoryId,
                   @Param("status") String status);

    Activity selectById(@Param("id") Integer id, @Param("userId") Integer userId);

    /** 行级悲观锁：审核/递补/取消释放名额时锁定活动行，串行化名额变更，防止并发超卖 */
    Activity selectForUpdate(@Param("id") Integer id);

    /** 定时任务：查询未来 windowMinutes 分钟内开始且尚未发送提醒的活动 */
    List<Activity> selectStartRemindCandidates(@Param("now") LocalDateTime now,
                                               @Param("windowEnd") LocalDateTime windowEnd);

    /** 标记活动开始提醒已发送（幂等） */
    int markStartReminded(@Param("id") Integer id);

    /** 定时任务：将已过结束时间仍为招募中的活动批量置为结束，返回受影响行数 */
    int closeEndedActivities(@Param("now") LocalDateTime now);

    int insert(Activity activity);

    int update(Activity activity);

    int deleteById(@Param("id") Integer id);

    List<Activity> selectRank(@Param("limit") int limit);

    /** 详情页曝光 +1，用于运营漏斗第一段 */
    int incrementViewCount(@Param("id") Integer id);

    /** 推荐候选：仍在招募、未开始、未截止的活动 */
    List<Activity> selectRecommendCandidates(@Param("now") LocalDateTime now);

    /** 某用户已报名（含候补）活动的分类分布，用于推荐加权 */
    List<Map<String, Object>> selectUserCategoryInterest(@Param("userId") Integer userId);
}
