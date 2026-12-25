package com.group3.activity.mapper;

import com.group3.activity.entity.Category;
import org.apache.ibatis.annotations.Param;
import java.util.List;

public interface CategoryMapper {
    List<Category> selectAll();
    Category selectById(@Param("id") Integer id);
    int insert(Category category);
    int update(Category category);
    int deleteById(@Param("id") Integer id);
}
