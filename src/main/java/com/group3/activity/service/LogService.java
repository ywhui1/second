package com.group3.activity.service;

import com.group3.activity.entity.OperationLog;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.LogMapper;
import org.springframework.stereotype.Service;

import javax.annotation.Resource;
import java.time.LocalDateTime;

@Service
public class LogService {

    @Resource
    private LogMapper logMapper;

    /** 记录一条操作日志 */
    public void save(User user, String module, String action, String requestUrl,
                     String params, String ip, String result) {
        OperationLog log = new OperationLog();
        if (user != null) {
            log.setUserId(user.getId());
            log.setUsername(user.getUsername());
        }
        log.setModule(module);
        log.setAction(action);
        log.setRequestUrl(requestUrl);
        log.setParams(params);
        log.setIp(ip);
        log.setResult(result);
        log.setCreateTime(LocalDateTime.now());
        logMapper.insert(log);
    }
}
