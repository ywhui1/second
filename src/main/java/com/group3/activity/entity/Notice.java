package com.group3.activity.entity;

import java.time.LocalDateTime;

/** 站内通知 sys_notice 对应实体 */
public class Notice {
    private Integer id;
    private Integer userId;
    /** WAITLIST-候补相关；REVIEW-审核结果；CHECKIN-签到；SYSTEM-系统提醒 */
    private String type;
    private String title;
    private String content;
    /** 0 未读 1 已读 */
    private Integer isRead;
    private LocalDateTime createTime;

    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }
    public Integer getUserId() { return userId; }
    public void setUserId(Integer userId) { this.userId = userId; }
    public String getType() { return type; }
    public void setType(String type) { this.type = type; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public Integer getIsRead() { return isRead; }
    public void setIsRead(Integer isRead) { this.isRead = isRead; }
    public LocalDateTime getCreateTime() { return createTime; }
    public void setCreateTime(LocalDateTime createTime) { this.createTime = createTime; }
}
