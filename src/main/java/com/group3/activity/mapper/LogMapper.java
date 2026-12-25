package com.group3.activity.mapper;

import com.group3.activity.entity.OperationLog;
import org.apache.ibatis.annotations.Param;
import java.util.List;

public interface LogMapper {
    int insert(OperationLog log);
    List<OperationLog> selectPage(@Param("offset") int offset,
                                 @Param("size") int size,
                                 @Param("keyword") String keyword);
    long countPage(@Param("keyword") String keyword);
}
