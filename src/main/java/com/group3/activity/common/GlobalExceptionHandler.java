package com.group3.activity.common;

import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import javax.servlet.http.HttpServletResponse;

/** 全局异常处理：业务异常按错误码设置 HTTP 状态，返回统一 JSON 结构 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(BusinessException.class)
    public Result<Void> handleBusiness(BusinessException e, HttpServletResponse response) {
        int code = e.getCode() == null ? 500 : e.getCode();
        response.setStatus(code);
        return Result.fail(code, e.getMessage());
    }

    @ExceptionHandler(Exception.class)
    public Result<Void> handleOther(Exception e, HttpServletResponse response) {
        response.setStatus(500);
        return Result.fail("系统异常：" + e.getMessage());
    }
}
