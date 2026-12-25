package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.PageResult;
import com.group3.activity.common.Result;
import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import com.group3.activity.entity.User;
import com.group3.activity.service.ActivityService;
import com.group3.activity.service.LogService;
import com.group3.activity.service.RegistrationService;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;
import java.util.List;

@RestController
@RequestMapping("/api/activities")
public class ActivityController {

    @Resource
    private ActivityService activityService;
    @Resource
    private RegistrationService registrationService;
    @Resource
    private LogService logService;

    @GetMapping
    public Result<PageResult<Activity>> page(@RequestParam(required = false) String keyword,
                                             @RequestParam(required = false) Integer categoryId,
                                             @RequestParam(required = false) String status,
                                             @RequestParam(defaultValue = "1") int page,
                                             @RequestParam(defaultValue = "10") int size,
                                             HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        Integer userId = user == null ? null : user.getId();
        // 未登录可浏览公开活动；列表按登录态返回我的报名状态
        return Result.ok(activityService.page(keyword, categoryId, status, page, size));
    }

    @GetMapping("/{id}")
    public Result<Activity> detail(@PathVariable Integer id, HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        Integer userId = user == null ? null : user.getId();
        return Result.ok(activityService.detail(id, userId));
    }

    /** 报名前冲突预检：返回与本人已报活动时间重叠的活动清单 */
    @GetMapping("/{id}/conflict")
    public Result<List<Activity>> conflict(@PathVariable Integer id, HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) {
            throw new BusinessException(401, "未登录");
        }
        return Result.ok(registrationService.conflictsForActivity(id, user));
    }

    @PostMapping
    public Result<Void> create(@RequestBody Activity activity, HttpSession session,
                                HttpServletRequest request) {
        User admin = requireAdmin(session);
        activityService.create(activity, admin);
        logService.save(admin, "活动管理", "发布活动", request.getRequestURI(), activity.getTitle(),
                        request.getRemoteAddr(), "成功");
        return Result.ok();
    }

    @PutMapping("/{id}")
    public Result<Void> update(@PathVariable Integer id, @RequestBody Activity activity,
                               HttpSession session) {
        requireAdmin(session);
        activity.setId(id);
        activityService.update(activity);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    public Result<Void> delete(@PathVariable Integer id, HttpSession session, HttpServletRequest request) {
        User admin = requireAdmin(session);
        activityService.delete(id);
        logService.save(admin, "活动管理", "删除活动", request.getRequestURI(), "id=" + id,
                        request.getRemoteAddr(), "成功");
        return Result.ok();
    }

    @GetMapping("/{id}/registrations")
    public Result<List<Registration>> registrations(@PathVariable Integer id,
                                                    @RequestParam(required = false) String status,
                                                    HttpSession session) {
        requireAdmin(session);
        return Result.ok(registrationService.listByActivity(id, status));
    }

    private User requireAdmin(HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) {
            throw new BusinessException(401, "未登录");
        }
        if (!"ADMIN".equals(user.getRole())) {
            throw new BusinessException(403, "无管理员权限");
        }
        return user;
    }
}
