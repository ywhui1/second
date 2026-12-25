package com.group3.activity.ws;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * 管理端实时事件广播：把报名、审核、签到等动作通过 /ws 推送给在线管理员，
 * 仅用于管理页动态流展示，不影响主业务事务；推送失败静默忽略。
 */
@Component
public class AdminEventBroadcaster {

    private static final Logger log = LoggerFactory.getLogger(AdminEventBroadcaster.class);
    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("HH:mm:ss");

    @Resource
    private WsSessionManager sessionManager;

    private final ObjectMapper objectMapper = new ObjectMapper();

    public void emit(String kind, String title, String content) {
        try {
            Map<String, Object> msg = new LinkedHashMap<>();
            msg.put("channel", "ADMIN_EVENT");
            msg.put("kind", kind);
            msg.put("title", title);
            msg.put("content", content);
            msg.put("time", LocalTime.now().format(FMT));
            sessionManager.broadcastAdmins(objectMapper.writeValueAsString(msg));
        } catch (Exception e) {
            log.debug("管理事件广播失败: {}", e.getMessage());
        }
    }
}
