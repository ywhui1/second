package com.group3.activity.mapper;

import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import org.apache.ibatis.annotations.Param;

import java.time.LocalDateTime;
import java.util.List;

public interface RegistrationMapper {
    List<Registration> selectByActivity(@Param("activityId") Integer activityId,
                                        @Param("status") String status);

    List<Registration> selectByUser(@Param("userId") Integer userId);

    Registration selectByActivityAndUser(@Param("activityId") Integer activityId,
                                         @Param("userId") Integer userId);

    Registration selectById(@Param("id") Integer id);

    int insert(Registration registration);

    int updateStatus(Registration registration);

    int countApprovedByActivity(@Param("activityId") Integer activityId);

    int countWaitlistByActivity(@Param("activityId") Integer activityId);

    int countCheckedInByActivity(@Param("activityId") Integer activityId);

    /** 候补排队序号：当前最大序号 + 1 */
    int nextQueueNo(@Param("activityId") Integer activityId);

    /** 取队首候补记录（序号最小，其次报名时间最早） */
    Registration selectFirstWaitlist(@Param("activityId") Integer activityId);

    /** 候补自动递补：置为已通过并清空排队序号 */
    int promoteWaitlist(@Param("id") Integer id,
                        @Param("reviewerId") Integer reviewerId,
                        @Param("reviewTime") LocalDateTime reviewTime,
                        @Param("remark") String remark);

    /** 签到核销（同时写入签到时间） */
    int markCheckedIn(@Param("id") Integer id);

    /** 某活动所有审核通过学生的用户编号，用于开始提醒群发 */
    List<Integer> selectApprovedUserIds(@Param("activityId") Integer activityId);

    /** 学生当前有效报名（待审、通过、候补）且尚未结束的活动，用于时间冲突检测 */
    List<Activity> selectActiveActivitiesByUser(@Param("userId") Integer userId,
                                               @Param("now") LocalDateTime now);
}
