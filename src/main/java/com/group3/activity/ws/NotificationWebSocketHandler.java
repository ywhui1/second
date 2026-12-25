package com.group3.activity.ws;

import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import javax.annotation.Resource;

/**
 * 通知通道 /ws：服务端只做下行推送，不处理客户端业务消息。
 */
@Component
public class NotificationWebSocketHandler extends TextWebSocketHandler {

    @Resource
    private WsSessionManager sessionManager;

    @Override
    public void afterConnectionEstablished(WebSocketSession session) {
        sessionManager.add(currentUserId(session), currentRole(session), session);
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        sessionManager.remove(currentUserId(session), session);
    }

    private Integer currentUserId(WebSocketSession session) {
        Object id = session.getAttributes().get(WsAuthHandshakeInterceptor.USER_ID_ATTR);
        return id instanceof Integer ? (Integer) id : null;
    }

    private String currentRole(WebSocketSession session) {
        Object role = session.getAttributes().get(WsAuthHandshakeInterceptor.USER_ROLE_ATTR);
        return role == null ? null : role.toString();
    }
}
