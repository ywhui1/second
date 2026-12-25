-- =============================================================
-- v3 升级脚本：活动评价、签到时间、活动开始提醒标记
-- 适用于已部署的 campus_activity 库（MySQL 8.0），幂等可重复执行
-- 第3组：魏泓宇、李蒙、张鑫跃、殷文辉
-- =============================================================
USE campus_activity;

-- 1) 活动评价表：学生对已参与活动打分评论，一人一活动一条（可修改）
CREATE TABLE IF NOT EXISTS activity_review (
    id              INT AUTO_INCREMENT PRIMARY KEY COMMENT '评价编号',
    activity_id     INT NOT NULL COMMENT '活动编号',
    user_id         INT NOT NULL COMMENT '评价学生编号',
    registration_id INT NULL COMMENT '关联报名记录',
    rating          TINYINT NOT NULL DEFAULT 5 COMMENT '评分 1-5',
    content         VARCHAR(500) COMMENT '评价内容',
    create_time     DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '首次评价时间',
    update_time     DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    UNIQUE KEY uk_review_activity_user (activity_id, user_id),
    INDEX idx_review_activity (activity_id),
    CONSTRAINT fk_review_activity FOREIGN KEY (activity_id) REFERENCES activity(id),
    CONSTRAINT fk_review_user FOREIGN KEY (user_id) REFERENCES sys_user(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='活动评价表';

-- 2) 签到时间：管理员核销时记录，供签到表导出
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity_registration' AND COLUMN_NAME='checkin_time');
SET @sql := IF(@exist=0,
    'ALTER TABLE activity_registration ADD COLUMN checkin_time DATETIME NULL COMMENT ''签到时间'' AFTER checked_in',
    'SELECT ''checkin_time already exists''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 3) 活动开始提醒幂等标记：定时任务发送前30分钟提醒后置 1
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='start_reminded');
SET @sql := IF(@exist=0,
    'ALTER TABLE activity ADD COLUMN start_reminded TINYINT NOT NULL DEFAULT 0 COMMENT ''开始提醒是否已发送：0否1是'' AFTER status',
    'SELECT ''start_reminded already exists''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 4) 清理 v2 实验性功能（动态二维码/GPS围栏/AI文案）残留结构；如需要历史流水请先备份
DROP TABLE IF EXISTS checkin_record;
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='checkin_enabled');
SET @sql := IF(@exist>0, 'ALTER TABLE activity DROP COLUMN checkin_enabled', 'SELECT ''no checkin_enabled''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='checkin_start');
SET @sql := IF(@exist>0, 'ALTER TABLE activity DROP COLUMN checkin_start', 'SELECT ''no checkin_start''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='checkin_end');
SET @sql := IF(@exist>0, 'ALTER TABLE activity DROP COLUMN checkin_end', 'SELECT ''no checkin_end''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='checkin_lat');
SET @sql := IF(@exist>0, 'ALTER TABLE activity DROP COLUMN checkin_lat', 'SELECT ''no checkin_lat''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='checkin_lng');
SET @sql := IF(@exist>0, 'ALTER TABLE activity DROP COLUMN checkin_lng', 'SELECT ''no checkin_lng''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='checkin_radius');
SET @sql := IF(@exist>0, 'ALTER TABLE activity DROP COLUMN checkin_radius', 'SELECT ''no checkin_radius''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @exist := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA='campus_activity' AND TABLE_NAME='activity' AND COLUMN_NAME='allow_mock');
SET @sql := IF(@exist>0, 'ALTER TABLE activity DROP COLUMN allow_mock', 'SELECT ''no allow_mock''');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
