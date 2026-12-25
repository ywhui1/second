package com.group3.activity.service;

import com.group3.activity.common.BusinessException;
import com.group3.activity.common.PasswordEncoder;
import com.group3.activity.entity.User;
import com.group3.activity.mapper.UserMapper;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import javax.annotation.Resource;

@Service
public class UserService {

    @Resource
    private UserMapper userMapper;

    /** 注册新用户（默认学生角色） */
    public User register(User dto) {
        if (!StringUtils.hasText(dto.getUsername())) {
            throw new BusinessException("用户名不能为空");
        }
        if (!StringUtils.hasText(dto.getPassword()) || dto.getPassword().length() < 6) {
            throw new BusinessException("密码长度不能少于 6 位");
        }
        if (userMapper.selectByUsername(dto.getUsername()) != null) {
            throw new BusinessException("用户名已存在");
        }
        User user = new User();
        user.setUsername(dto.getUsername().trim());
        user.setPassword(PasswordEncoder.encode(dto.getPassword()));
        user.setRealName(dto.getRealName());
        user.setStudentNo(dto.getStudentNo());
        user.setPhone(dto.getPhone());
        user.setEmail(dto.getEmail());
        user.setRole("STUDENT");
        user.setStatus("ENABLED");
        userMapper.insert(user);
        return toSafeUser(user);
    }

    /** 登录校验，成功返回不含密码的用户信息 */
    public User login(String username, String password) {
        User user = userMapper.selectByUsername(username);
        if (user == null) {
            throw new BusinessException("用户名或密码错误");
        }
        if ("DISABLED".equals(user.getStatus())) {
            throw new BusinessException("账号已停用，请联系管理员");
        }
        if (!PasswordEncoder.matches(password, user.getPassword())) {
            throw new BusinessException("用户名或密码错误");
        }
        return toSafeUser(user);
    }

    public void updateProfile(User loginUser, User dto) {
        User user = userMapper.selectById(loginUser.getId());
        if (user == null) {
            throw new BusinessException("用户不存在");
        }
        user.setRealName(dto.getRealName());
        user.setPhone(dto.getPhone());
        user.setEmail(dto.getEmail());
        user.setStudentNo(dto.getStudentNo());
        user.setAvatar(dto.getAvatar());
        userMapper.update(user);
    }

    public void changePassword(User loginUser, String oldPassword, String newPassword) {
        User user = userMapper.selectById(loginUser.getId());
        if (user == null || !PasswordEncoder.matches(oldPassword, user.getPassword())) {
            throw new BusinessException("原密码不正确");
        }
        if (!StringUtils.hasText(newPassword) || newPassword.length() < 6) {
            throw new BusinessException("新密码长度不能少于 6 位");
        }
        userMapper.updatePassword(loginUser.getId(), PasswordEncoder.encode(newPassword));
    }

    /** 按主键读取用户（不含密码），用于刷新会话中的信用分等动态字段 */
    public User getById(Integer id) {
        return toSafeUser(userMapper.selectById(id));
    }

    /** 去除密码字段，避免返回给前端 */
    public User toSafeUser(User user) {
        if (user == null) return null;
        user.setPassword(null);
        return user;
    }
}
