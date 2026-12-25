package com.group3.activity.mapper;

import com.group3.activity.entity.Review;
import org.apache.ibatis.annotations.Param;

import java.util.List;
import java.util.Map;

public interface ReviewMapper {

    /** 新增或按 (activity_id,user_id) 唯一键更新评价 */
    int upsert(Review review);

    List<Review> selectByActivity(@Param("activityId") Integer activityId);

    /** 返回 avgRating（保留1位小数）与 reviewCount */
    Map<String, Object> selectStats(@Param("activityId") Integer activityId);

    Review selectByActivityAndUser(@Param("activityId") Integer activityId,
                                  @Param("userId") Integer userId);

    Review selectById(@Param("id") Integer id);

    int deleteById(@Param("id") Integer id);
}
