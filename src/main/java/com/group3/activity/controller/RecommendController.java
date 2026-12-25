package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.User;
import com.group3.activity.service.RecommendService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import javax.annotation.Resource;
import javax.servlet.http.HttpSession;
import java.util.List;
import java.util.Map;

/** 个性化推荐：登录后按四项加权给出推荐活动与可解释理由 */
@RestController
@RequestMapping("/api/recommend")
public class RecommendController {

    @Resource
    private RecommendService recommendService;

    @GetMapping
    public Result<List<Map<String, Object>>> list(@RequestParam(defaultValue = "6") int limit,
                                                  HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) {
            throw new BusinessException(401, "未登录");
        }
        if (limit < 1 || limit > 12) {
            limit = 6;
        }
        return Result.ok(recommendService.recommend(user, limit));
    }
}
