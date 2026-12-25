package com.group3.activity.mapper;

import com.group3.activity.entity.User;
import org.apache.ibatis.annotations.Param;
import java.util.List;

public interface UserMapper {
    User selectByUsername(@Param("username") String username);
    User selectById(@Param("id") Integer id);
    List<User> selectAll();
    int insert(User user);
    int update(User user);
    int updatePassword(@Param("id") Integer id, @Param("password") String password);
    /** 信用分增减：delta 可为负值，结果限制在 0~120 */
    int updateCredit(@Param("id") Integer id, @Param("delta") Integer delta);
}
