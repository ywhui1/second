package com.group3.activity.ws;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;

import java.io.IOException;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * WebSocket 在线连接管理：按用户编号维护其全部标签页连接，支持单点/多端推送；
 * 同时维护管理员连接集合，用于报名、审核、签到等管理事件的实时广播。
 */
@Component
public class WsSessionManager {

    private static final Logger log = LoggerFactory.getLogger(WsSessionManager.class);

    private final ConcurrentHashMap<Integer, Set<WebSocketSession>> userSessions = new ConcurrentHashMap<>();
    private final Set<WebSocketSession> adminSessions = ConcurrentHashMap.newKeySet();

    public void add(Integer userId, WebSocketSession session) {
        if (userId == null) {
            return;
        }
        userSessions.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(session);
        log.debug("WS 连接建立 userId={} sessionId={} 当前连接数={}", userId, session.getId(),
                userSessions.get(userId).size());
    }

    /** 建立连接并登记角色，管理员连接进入广播集合 */
    public void add(Integer userId, String role, WebSocketSession session) {
        add(userId, session);
        if ("ADMIN".equals(role)) {
            adminSessions.add(session);
        }
    }

    public void remove(Integer userId, WebSocketSession session) {
        adminSessions.remove(session);
        if (userId == null) {
            return;
        }
        Set<WebSocketSession> set = userSessions.get(userId);
        if (set != null) {
            set.remove(session);
            if (set.isEmpty()) {
                userSessions.remove(userId);
            }
        }
    }

    /** 向某用户的所有在线连接推送文本消息；离线时静默跳过（通知已落库，可在站内信查看） */
    public void sendToUser(Integer userId, String payload) {
        Set<WebSocketSession> set = userId == null ? null : userSessions.get(userId);
        if (set == null || set.isEmpty()) {
            return;
        }
        for (WebSocketSession session : set) {
            sendQuietly(session, payload, userId);
        }
    }

    /** 向所有在线管理员广播管理事件（报名/审核/签到动态） */
    public void broadcastAdmins(String payload) {
        if (adminSessions.isEmpty()) {
            return;
        }
        for (WebSocketSession session : adminSessions) {
            sendQuietly(session, payload, null);
        }
    }

    private void sendQuietly(WebSocketSession session, String payload, Integer userId) {
        if (!session.isOpen()) {
            adminSessions.remove(session);
            if (userId != null) {
                remove(userId, session);
            }
            return;
        }
        try {
            // 同一 session 的并发发送需加锁，避免 TEXT_PARTIAL_WRITING
            synchronized (session) {
                session.sendMessage(new TextMessage(payload));
            }
        } catch (IOException e) {
            log.debug("WS 推送失败 userId={} sessionId={}: {}", userId, session.getId(), e.getMessage());
            adminSessions.remove(session);
            if (userId != null) {
                remove(userId, session);
            }
        }
    }

    public int onlineCount() {
        return userSessions.size();
    }

    public int adminCount() {
        return adminSessions.size();
    }
}
