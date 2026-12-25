package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.PageResult;
import com.group3.activity.common.Result;
import com.group3.activity.entity.OperationLog;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.LogMapper;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.servlet.http.HttpSession;
import java.util.List;

@RestController
@RequestMapping("/api/logs")
public class LogController {

    @Resource
    private LogMapper logMapper;

    @GetMapping
    public Result<PageResult<OperationLog>> page(@RequestParam(required = false) String keyword,
                                                 @RequestParam(defaultValue = "1") int page,
                                                 @RequestParam(defaultValue = "10") int size,
                                                 HttpSession session) {
        requireAdmin(session);
        if (page < 1) page = 1;
        int offset = (page - 1) * size;
        List<OperationLog> list = logMapper.selectPage(offset, size, keyword);
        long total = logMapper.countPage(keyword);
        return Result.ok(new PageResult<>(list, total, page, size));
    }

    private void requireAdmin(HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) throw new BusinessException(401, "未登录");
        if (!"ADMIN".equals(user.getRole())) throw new BusinessException(403, "无管理员权限");
    }
}
