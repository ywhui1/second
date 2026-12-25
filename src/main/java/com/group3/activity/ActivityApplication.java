package com.group3.activity;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * 校园活动管理系统启动类。
 * 第3组：魏泓宇、殷文辉、张鑫跃、李蒙
 */
@EnableScheduling
@SpringBootApplication
@MapperScan("com.group3.activity.mapper")
public class ActivityApplication {
    public static void main(String[] args) {
        SpringApplication.run(ActivityApplication.class, args);
    }
}
