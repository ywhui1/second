package com.group3.activity.mapper;

import com.group3.activity.entity.Notice;
import org.apache.ibatis.annotations.Param;

import java.util.List;

public interface NoticeMapper {
    int insert(Notice notice);

    List<Notice> selectByUser(@Param("userId") Integer userId);

    int countUnread(@Param("userId") Integer userId);

    int markAllRead(@Param("userId") Integer userId);
}
