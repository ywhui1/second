package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.User;
import com.group3.activity.service.LogService;
import com.group3.activity.service.UserService;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;
import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    @Resource
    private UserService userService;
    @Resource
    private LogService logService;

    @PostMapping("/register")
    public Result<User> register(@RequestBody User dto, HttpServletRequest request) {
        User user = userService.register(dto);
        logService.save(user, "用户管理", "注册", request.getRequestURI(), null,
                        request.getRemoteAddr(), "成功");
        return Result.ok(user);
    }

    @PostMapping("/login")
    public Result<User> login(@RequestBody Map<String, String> body,
                              HttpServletRequest request, HttpSession session) {
        String username = body.get("username");
        String password = body.get("password");
        User user = userService.login(username, password);
        session.setAttribute("currentUser", user);
        logService.save(user, "用户管理", "登录", request.getRequestURI(), null,
                        request.getRemoteAddr(), "成功");
        return Result.ok(user);
    }

    @PostMapping("/logout")
    public Result<Void> logout(HttpServletRequest request, HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        logService.save(user, "用户管理", "退出登录", request.getRequestURI(), null,
                        request.getRemoteAddr(), "成功");
        session.invalidate();
        return Result.ok();
    }

    @GetMapping("/current")
    public Result<User> current(HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) {
            throw new BusinessException(401, "未登录");
        }
        // 每次取当前用户时回读数据库，保证信用分等动态字段不过期
        User fresh = userService.getById(user.getId());
        if (fresh != null) {
            session.setAttribute("currentUser", fresh);
            user = fresh;
        }
        return Result.ok(user);
    }

    @PutMapping("/profile")
    public Result<Void> updateProfile(@RequestBody User dto, HttpSession session) {
        User loginUser = (User) session.getAttribute("currentUser");
        userService.updateProfile(loginUser, dto);
        loginUser.setRealName(dto.getRealName());
        loginUser.setPhone(dto.getPhone());
        loginUser.setEmail(dto.getEmail());
        return Result.ok();
    }

    @PutMapping("/password")
    public Result<Void> changePassword(@RequestBody Map<String, String> body, HttpSession session) {
        User loginUser = (User) session.getAttribute("currentUser");
        userService.changePassword(loginUser, body.get("oldPassword"), body.get("newPassword"));
        return Result.ok();
    }
}
