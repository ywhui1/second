package com.group3.activity.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.group3.activity.entity.Notice;
import com.group3.activity.mapper.NoticeMapper;
import com.group3.activity.ws.WsSessionManager;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import javax.annotation.Resource;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** 站内通知：候补递补、审核结果、签到提醒等消息落库，并通过 WebSocket 实时推送 */
@Service
public class NoticeService {

    private static final Logger log = LoggerFactory.getLogger(NoticeService.class);

    @Resource
    private NoticeMapper noticeMapper;
    @Resource
    private WsSessionManager wsSessionManager;
    @Resource
    private ObjectMapper objectMapper;

    public void push(Integer userId, String type, String title, String content) {
        if (userId == null) {
            return;
        }
        Notice notice = new Notice();
        notice.setUserId(userId);
        notice.setType(type);
        notice.setTitle(title);
        notice.setContent(content);
        notice.setIsRead(0);
        noticeMapper.insert(notice);

        // 在线则实时推送；离线用户下次进入“我的报名”仍可看到未读站内信
        try {
            Map<String, Object> payload = new LinkedHashMap<>();
            payload.put("channel", "NOTICE");
            payload.put("id", notice.getId());
            payload.put("type", type);
            payload.put("title", title);
            payload.put("content", content);
            payload.put("unread", noticeMapper.countUnread(userId));
            wsSessionManager.sendToUser(userId, objectMapper.writeValueAsString(payload));
        } catch (Exception e) {
            log.debug("WebSocket 通知推送失败 userId={}: {}", userId, e.getMessage());
        }
    }

    public List<Notice> list(Integer userId) {
        return noticeMapper.selectByUser(userId);
    }

    public int unread(Integer userId) {
        return noticeMapper.countUnread(userId);
    }

    public void readAll(Integer userId) {
        noticeMapper.markAllRead(userId);
    }
}
