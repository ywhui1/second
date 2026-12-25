package com.group3.activity.common;

import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;

/**
 * 课程项目使用的轻量密码摘要工具（MD5 + 固定盐）。
 * 说明：生产环境建议替换为 BCrypt；本工具仅用于教学演示，不存储明文密码。
 */
public final class PasswordEncoder {

    private static final String SALT = "group3@activity";

    private PasswordEncoder() {}

    public static String encode(String rawPassword) {
        if (rawPassword == null) {
            throw new BusinessException("密码不能为空");
        }
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] digest = md.digest((SALT + rawPassword).getBytes("UTF-8"));
            StringBuilder sb = new StringBuilder();
            for (byte b : digest) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (NoSuchAlgorithmException | java.io.UnsupportedEncodingException e) {
            throw new BusinessException("密码加密失败");
        }
    }

    public static boolean matches(String rawPassword, String encoded) {
        return encode(rawPassword).equalsIgnoreCase(encoded);
    }
}
