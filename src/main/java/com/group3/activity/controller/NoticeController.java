package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.Notice;
import com.group3.activity.entity.User;
import com.group3.activity.service.NoticeService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.annotation.Resource;
import javax.servlet.http.HttpSession;
import java.util.List;

/** 站内通知：候补递补、审核结果、签到提醒 */
@RestController
@RequestMapping("/api/notices")
public class NoticeController {

    @Resource
    private NoticeService noticeService;

    @GetMapping
    public Result<List<Notice>> list(HttpSession session) {
        return Result.ok(noticeService.list(requireLogin(session).getId()));
    }

    @GetMapping("/unread")
    public Result<Integer> unread(HttpSession session) {
        return Result.ok(noticeService.unread(requireLogin(session).getId()));
    }

    @PutMapping("/read")
    public Result<Void> readAll(HttpSession session) {
        noticeService.readAll(requireLogin(session).getId());
        return Result.ok();
    }

    private User requireLogin(HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) {
            throw new BusinessException(401, "未登录");
        }
        return user;
    }
}
