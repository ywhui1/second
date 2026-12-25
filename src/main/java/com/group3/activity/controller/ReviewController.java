package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.Review;
import com.group3.activity.entity.User;
import com.group3.activity.service.ReviewService;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.servlet.http.HttpSession;
import java.util.Map;

/** 活动评价：活动页公开查看，学生提交/修改，管理员删除不当评价 */
@RestController
@RequestMapping("/api")
public class ReviewController {

    @Resource
    private ReviewService reviewService;

    @GetMapping("/activities/{activityId}/reviews")
    public Result<Map<String, Object>> list(@PathVariable Integer activityId, HttpSession session) {
        Map<String, Object> data = reviewService.listByActivity(activityId);
        User user = (User) session.getAttribute("currentUser");
        if (user != null) {
            data.put("myReview", reviewService.myReview(activityId, user.getId()));
        }
        return Result.ok(data);
    }

    @PostMapping("/activities/{activityId}/reviews")
    public Result<Review> submit(@PathVariable Integer activityId,
                                 @RequestBody Map<String, Object> body,
                                 HttpSession session) {
        User user = requireLogin(session);
        Integer rating = body.get("rating") == null ? null : Integer.valueOf(body.get("rating").toString());
        String content = body.get("content") == null ? null : body.get("content").toString();
        return Result.ok(reviewService.submit(activityId, rating, content, user));
    }

    @DeleteMapping("/admin/reviews/{id}")
    public Result<Void> delete(@PathVariable Integer id, HttpSession session) {
        User admin = requireAdmin(session);
        reviewService.delete(id);
        return Result.ok();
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
