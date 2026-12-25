package com.group3.activity.controller;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.Result;
import com.group3.activity.entity.Category;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.CategoryMapper;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.servlet.http.HttpSession;
import java.util.List;

@RestController
@RequestMapping("/api/categories")
public class CategoryController {

    @Resource
    private CategoryMapper categoryMapper;

    @GetMapping
    public Result<List<Category>> list() {
        return Result.ok(categoryMapper.selectAll());
    }

    @PostMapping
    public Result<Void> create(@RequestBody Category category, HttpSession session) {
        requireAdmin(session);
        categoryMapper.insert(category);
        return Result.ok();
    }

    @PutMapping("/{id}")
    public Result<Void> update(@PathVariable Integer id, @RequestBody Category category,
                               HttpSession session) {
        requireAdmin(session);
        category.setId(id);
        categoryMapper.update(category);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    public Result<Void> delete(@PathVariable Integer id, HttpSession session) {
        requireAdmin(session);
        categoryMapper.deleteById(id);
        return Result.ok();
    }

    private void requireAdmin(HttpSession session) {
        User user = (User) session.getAttribute("currentUser");
        if (user == null) throw new BusinessException(401, "未登录");
        if (!"ADMIN".equals(user.getRole())) throw new BusinessException(403, "无管理员权限");
    }
}
