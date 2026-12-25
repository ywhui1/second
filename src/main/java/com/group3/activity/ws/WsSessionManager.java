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
 * WebSocket 在线连接管理：按用户编号维护其全部标签页连接，支持单点/多端推送。
 */
@Component
public class WsSessionManager {

    private static final Logger log = LoggerFactory.getLogger(WsSessionManager.class);

    private final ConcurrentHashMap<Integer, Set<WebSocketSession>> userSessions = new ConcurrentHashMap<>();

    public void add(Integer userId, WebSocketSession session) {
        if (userId == null) {
            return;
        }
        userSessions.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(session);
        log.debug("WS 连接建立 userId={} sessionId={} 当前连接数={}", userId, session.getId(),
                userSessions.get(userId).size());
    }

    public void remove(Integer userId, WebSocketSession session) {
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
            if (!session.isOpen()) {
                remove(userId, session);
                continue;
            }
            try {
                // 同一 session 的并发发送需加锁，避免 TEXT_PARTIAL_WRITING
                synchronized (session) {
                    session.sendMessage(new TextMessage(payload));
                }
            } catch (IOException e) {
                log.debug("WS 推送失败 userId={} sessionId={}: {}", userId, session.getId(), e.getMessage());
                remove(userId, session);
            }
        }
    }

    public int onlineCount() {
        return userSessions.size();
    }
}
