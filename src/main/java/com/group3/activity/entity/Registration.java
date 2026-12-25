package com.group3.activity.entity;

import java.time.LocalDateTime;

/** 报名表 activity_registration 对应实体 */
public class Registration {
    private Integer id;
    private Integer activityId;
    private Integer userId;
    /** PENDING-待审核；APPROVED-已通过；WAITLIST-候补中；REJECTED-已驳回；CANCELED-已取消 */
    private String status;
    /** 候补排队序号，越小越靠前 */
    private Integer queueNo;
    /** 是否已签到到场：0 否 1 是 */
    private Integer checkedIn;
    /** 管理员签到核销时间 */
    private LocalDateTime checkinTime;
    /** 该次报名产生的信用分变动 */
    private Integer creditDelta;
    private LocalDateTime applyTime;
    private LocalDateTime reviewTime;
    private Integer reviewerId;
    private String remark;
    private LocalDateTime createTime;

    // 联表展示字段
    private String activityTitle;
    private String categoryName;
    private String userName;
    private String realName;
    private String studentNo;
    private String phone;
    private String location;
    private LocalDateTime startTime;
    private LocalDateTime endTime;
    private Integer creditScore;
    /** 当前学生是否已评价该活动（联表子查询） */
    private Integer reviewed;

    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }
    public Integer getActivityId() { return activityId; }
    public void setActivityId(Integer activityId) { this.activityId = activityId; }
    public Integer getUserId() { return userId; }
    public void setUserId(Integer userId) { this.userId = userId; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public Integer getQueueNo() { return queueNo; }
    public void setQueueNo(Integer queueNo) { this.queueNo = queueNo; }
    public Integer getCheckedIn() { return checkedIn; }
    public void setCheckedIn(Integer checkedIn) { this.checkedIn = checkedIn; }
    public LocalDateTime getCheckinTime() { return checkinTime; }
    public void setCheckinTime(LocalDateTime checkinTime) { this.checkinTime = checkinTime; }
    public Integer getCreditDelta() { return creditDelta; }
    public void setCreditDelta(Integer creditDelta) { this.creditDelta = creditDelta; }
    public LocalDateTime getApplyTime() { return applyTime; }
    public void setApplyTime(LocalDateTime applyTime) { this.applyTime = applyTime; }
    public LocalDateTime getReviewTime() { return reviewTime; }
    public void setReviewTime(LocalDateTime reviewTime) { this.reviewTime = reviewTime; }
    public Integer getReviewerId() { return reviewerId; }
    public void setReviewerId(Integer reviewerId) { this.reviewerId = reviewerId; }
    public String getRemark() { return remark; }
    public void setRemark(String remark) { this.remark = remark; }
    public LocalDateTime getCreateTime() { return createTime; }
    public void setCreateTime(LocalDateTime createTime) { this.createTime = createTime; }
    public String getActivityTitle() { return activityTitle; }
    public void setActivityTitle(String activityTitle) { this.activityTitle = activityTitle; }
    public String getCategoryName() { return categoryName; }
    public void setCategoryName(String categoryName) { this.categoryName = categoryName; }
    public String getUserName() { return userName; }
    public void setUserName(String userName) { this.userName = userName; }
    public String getRealName() { return realName; }
    public void setRealName(String realName) { this.realName = realName; }
    public String getStudentNo() { return studentNo; }
    public void setStudentNo(String studentNo) { this.studentNo = studentNo; }
    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }
    public String getLocation() { return location; }
    public void setLocation(String location) { this.location = location; }
    public LocalDateTime getStartTime() { return startTime; }
    public void setStartTime(LocalDateTime startTime) { this.startTime = startTime; }
    public LocalDateTime getEndTime() { return endTime; }
    public void setEndTime(LocalDateTime endTime) { this.endTime = endTime; }
    public Integer getReviewed() { return reviewed; }
    public void setReviewed(Integer reviewed) { this.reviewed = reviewed; }
    public Integer getCreditScore() { return creditScore; }
    public void setCreditScore(Integer creditScore) { this.creditScore = creditScore; }
}
