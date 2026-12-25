package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import com.group3.activity.entity.User;
import com.group3.activity.service.ExportService;
import com.group3.activity.service.LogService;
import com.group3.activity.service.RegistrationService;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class RegistrationController {

    @Resource
    private RegistrationService registrationService;
    @Resource
    private LogService logService;
    @Resource
    private ExportService exportService;

    @PostMapping("/activities/{activityId}/register")
    public Result<Map<String, Object>> register(@PathVariable Integer activityId, HttpSession session,
                                                HttpServletRequest request) {
        User user = requireLogin(session);
        Map<String, Object> result = registrationService.register(activityId, user);
        logService.save(user, "报名管理", "活动报名", request.getRequestURI(), "activityId=" + activityId,
                        request.getRemoteAddr(), "成功");
        return Result.ok(result);
    }

    @DeleteMapping("/registrations/{id}/cancel")
    public Result<Void> cancel(@PathVariable Integer id, HttpSession session) {
        User user = requireLogin(session);
        registrationService.cancel(id, user);
        return Result.ok();
    }

    @PutMapping("/registrations/{id}/review")
    public Result<Map<String, Object>> review(@PathVariable Integer id, @RequestBody Map<String, Object> body,
                                              HttpSession session, HttpServletRequest request) {
        User admin = requireAdmin(session);
        boolean approved = Boolean.TRUE.equals(body.get("approved"));
        String remark = (String) body.get("remark");
        Map<String, Object> result = registrationService.review(id, approved, admin, remark);
        logService.save(admin, "报名审核", approved ? "审核通过" : "审核驳回",
                        request.getRequestURI(), "registrationId=" + id, request.getRemoteAddr(), "成功");
        return Result.ok(result);
    }

    /** 签到核销：活动当天由管理员对已通过学生逐个核销 */
    @PutMapping("/registrations/{id}/checkin")
    public Result<Void> checkin(@PathVariable Integer id, HttpSession session, HttpServletRequest request) {
        User admin = requireAdmin(session);
        registrationService.checkin(id, admin);
        logService.save(admin, "报名审核", "签到核销", request.getRequestURI(), "registrationId=" + id,
                        request.getRemoteAddr(), "成功");
        return Result.ok();
    }

    /** 导出某活动的报名名单与签到记录（xlsx，双工作表） */
    @GetMapping("/admin/activities/{id}/export")
    // 实际完整路径为 /api/admin/activities/{id}/export（类上已有 /api 前缀）
    public void exportRegistrations(@PathVariable Integer id, HttpSession session,
                                    HttpServletResponse response) throws IOException {
        requireAdmin(session);
        byte[] bytes = exportService.exportRegistrationWorkbook(id);
        String fileName = URLEncoder.encode("活动" + id + "_报名签到表.xlsx", StandardCharsets.UTF_8.name())
                .replace("+", "%20");
        response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        response.setHeader("Content-Disposition", "attachment; filename*=UTF-8''" + fileName);
        response.setContentLength(bytes.length);
        response.getOutputStream().write(bytes);
        response.getOutputStream().flush();
    }

    @GetMapping("/my/registrations")
    public Result<List<Registration>> myRegistrations(HttpSession session) {
        User user = requireLogin(session);
        return Result.ok(registrationService.myRegistrations(user.getId()));
    }

    private User requireLogin(HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) {
            throw new BusinessException(401, "未登录");
        }
        return user;
    }

    private User requireAdmin(HttpSession session) {
        User user = requireLogin(session);
        if (!"ADMIN".equals(user.getRole())) {
            throw new BusinessException(403, "无管理员权限");
        }
        return user;
    }
}
