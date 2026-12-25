-- =============================================================
-- 校园活动管理系统 数据库初始化脚本
-- 数据库：MySQL 8.0   字符集：utf8mb4
-- 第3组：魏泓宇、殷文辉、张鑫跃、李蒙
-- =============================================================

DROP DATABASE IF EXISTS campus_activity;
CREATE DATABASE campus_activity DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE campus_activity;

-- ---------- 用户表 ----------
CREATE TABLE sys_user (
    id          INT AUTO_INCREMENT PRIMARY KEY COMMENT '用户编号',
    username    VARCHAR(50)  NOT NULL COMMENT '登录名',
    password    VARCHAR(100) NOT NULL COMMENT '密码摘要（MD5+盐）',
    real_name   VARCHAR(50)  COMMENT '姓名',
    role        VARCHAR(20)  NOT NULL DEFAULT 'STUDENT' COMMENT '角色：ADMIN/STUDENT',
    student_no  VARCHAR(30)  COMMENT '学号',
    phone       VARCHAR(20)  COMMENT '联系电话',
    email       VARCHAR(50)  COMMENT '邮箱',
    avatar      VARCHAR(255) COMMENT '头像地址',
    status      VARCHAR(20)  NOT NULL DEFAULT 'ENABLED' COMMENT '状态：ENABLED/DISABLED',
    credit_score INT NOT NULL DEFAULT 100 COMMENT '信用分：初始100，取消-1、缺席-3、签到+1',
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    UNIQUE KEY uk_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

-- ---------- 活动分类表 ----------
CREATE TABLE activity_category (
    id          INT AUTO_INCREMENT PRIMARY KEY COMMENT '分类编号',
    category_name VARCHAR(50) NOT NULL COMMENT '分类名称',
    description VARCHAR(255) COMMENT '分类描述',
    sort        INT DEFAULT 0 COMMENT '排序号',
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='活动分类表';

-- ---------- 活动表 ----------
CREATE TABLE activity (
    id              INT AUTO_INCREMENT PRIMARY KEY COMMENT '活动编号',
    title           VARCHAR(100) NOT NULL COMMENT '活动标题',
    category_id     INT NOT NULL COMMENT '分类编号',
    organizer       VARCHAR(80)  COMMENT '举办方',
    location        VARCHAR(120) COMMENT '活动地点',
    start_time      DATETIME     COMMENT '活动开始时间',
    end_time        DATETIME     COMMENT '活动结束时间',
    signup_deadline DATETIME     COMMENT '报名截止时间',
    capacity        INT NOT NULL DEFAULT 0 COMMENT '报名名额',
    description     TEXT         COMMENT '活动详情',
    cover_image     VARCHAR(255) COMMENT '封面图地址',
    view_count      INT NOT NULL DEFAULT 0 COMMENT '详情页浏览次数，用于运营漏斗曝光量口径',
    status          VARCHAR(20)  NOT NULL DEFAULT 'PUBLISHED' COMMENT 'PUBLISHED/CLOSED/CANCELED',
    start_reminded  TINYINT      NOT NULL DEFAULT 0 COMMENT '开始提醒是否已发送：0否1是',
    creator_id      INT          COMMENT '创建人编号',
    create_time     DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_time     DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    INDEX idx_category (category_id),
    INDEX idx_status (status),
    CONSTRAINT fk_activity_category FOREIGN KEY (category_id) REFERENCES activity_category(id),
    CONSTRAINT fk_activity_creator FOREIGN KEY (creator_id) REFERENCES sys_user(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='活动表';

-- ---------- 报名表 ----------
CREATE TABLE activity_registration (
    id          INT AUTO_INCREMENT PRIMARY KEY COMMENT '报名编号',
    activity_id INT NOT NULL COMMENT '活动编号',
    user_id     INT NOT NULL COMMENT '报名人编号',
    status      VARCHAR(20) NOT NULL DEFAULT 'PENDING' COMMENT 'PENDING待审/APPROVED通过/WAITLIST候补/REJECTED驳回/CANCELED取消',
    queue_no    INT COMMENT '候补排队序号，仅 WAITLIST 有值，越小越靠前',
    checked_in  TINYINT NOT NULL DEFAULT 0 COMMENT '是否已签到：0未签到 1已到场',
    checkin_time DATETIME COMMENT '管理员签到核销时间',
    credit_delta INT NOT NULL DEFAULT 0 COMMENT '该次报名产生的信用分变动',
    apply_time  DATETIME COMMENT '报名时间',
    review_time DATETIME COMMENT '审核时间',
    reviewer_id INT COMMENT '审核人编号',
    remark      VARCHAR(255) COMMENT '审核备注',
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    INDEX idx_waitlist (activity_id, status, queue_no),
    UNIQUE KEY uk_activity_user (activity_id, user_id),
    CONSTRAINT fk_reg_activity FOREIGN KEY (activity_id) REFERENCES activity(id),
    CONSTRAINT fk_reg_user FOREIGN KEY (user_id) REFERENCES sys_user(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='报名表';

-- ---------- 操作日志表 ----------
CREATE TABLE operation_log (
    id          INT AUTO_INCREMENT PRIMARY KEY COMMENT '日志编号',
    user_id     INT COMMENT '操作人编号',
    username    VARCHAR(50) COMMENT '操作人登录名',
    module      VARCHAR(30) COMMENT '业务模块',
    action      VARCHAR(50) COMMENT '操作类型',
    request_url VARCHAR(255) COMMENT '请求地址',
    params      VARCHAR(1000) COMMENT '请求参数摘要',
    ip          VARCHAR(50) COMMENT '客户端 IP',
    result      VARCHAR(20) COMMENT '操作结果',
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
    INDEX idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='操作日志表';

-- ---------- 站内通知表（候补递补、审核结果、签到提醒） ----------
CREATE TABLE sys_notice (
    id          INT AUTO_INCREMENT PRIMARY KEY COMMENT '通知编号',
    user_id     INT NOT NULL COMMENT '接收人编号',
    type        VARCHAR(30) NOT NULL COMMENT 'WAITLIST/REVIEW/CHECKIN/SYSTEM',
    title       VARCHAR(100) NOT NULL COMMENT '通知标题',
    content     VARCHAR(500) COMMENT '通知正文',
    is_read     TINYINT NOT NULL DEFAULT 0 COMMENT '是否已读：0未读 1已读',
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    INDEX idx_user_read (user_id, is_read),
    CONSTRAINT fk_notice_user FOREIGN KEY (user_id) REFERENCES sys_user(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='站内通知表';

-- ---------- 活动评价表（签到/参与后评分，一人一活动可修改） ----------
CREATE TABLE activity_review (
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

-- ---------- 初始数据 ----------
INSERT INTO sys_user(username, password, real_name, role, student_no, phone, email, status)
VALUES ('admin', 'a5c67589c52a250c6fcf37b3708665bb', '系统管理员', 'ADMIN', '00000000', '13800000000', 'admin@group3.edu', 'ENABLED'),
       ('student', '8d4c79a058fb7942396a7fcfd61842dc', '张同学', 'STUDENT', '2024112101594', '13900000000', 'student@group3.edu', 'ENABLED');


-- 补充管理员与学生账号
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('admin2','a5c67589c52a250c6fcf37b3708665bb','李管理员','ADMIN','00000001','13800000001','admin2@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('wangfang','8d4c79a058fb7942396a7fcfd61842dc','王芳','STUDENT','2024112101001','13901121001','wangfang@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('liwei','8d4c79a058fb7942396a7fcfd61842dc','李伟','STUDENT','2024112101002','13901121002','liwei@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('zhangna','8d4c79a058fb7942396a7fcfd61842dc','张娜','STUDENT','2024112101003','13901121003','zhangna@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('liuqiang','8d4c79a058fb7942396a7fcfd61842dc','刘强','STUDENT','2024112101004','13901121004','liuqiang@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('chenjing','8d4c79a058fb7942396a7fcfd61842dc','陈静','STUDENT','2024112101005','13901121005','chenjing@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('yangbo','8d4c79a058fb7942396a7fcfd61842dc','杨博','STUDENT','2024112101006','13901121006','yangbo@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('zhaolei','8d4c79a058fb7942396a7fcfd61842dc','赵磊','STUDENT','2024112101007','13901121007','zhaolei@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('huimin','8d4c79a058fb7942396a7fcfd61842dc','胡敏','STUDENT','2024112101008','13901121008','huimin@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('wujun','8d4c79a058fb7942396a7fcfd61842dc','吴军','STUDENT','2024112101009','13901121009','wujun@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('xuqing','8d4c79a058fb7942396a7fcfd61842dc','徐晴','STUDENT','2024112101010','13901121010','xuqing@campus.edu.cn','ENABLED',NOW(),NOW());


INSERT INTO activity_category(category_name, description, sort)
VALUES ('文艺体育', '文艺演出、体育竞赛与健身活动', 1),
       ('学术科技', '讲座、竞赛、科创与研讨活动', 2),
       ('公益志愿', '志愿服务、公益宣传与实践活动', 3),
       ('实践拓展', '社会实践、交流拓展与团队活动', 4);

INSERT INTO activity(title, category_id, organizer, location, start_time, end_time, signup_deadline,
                     capacity, description, status, creator_id)
VALUES ('校园十佳歌手大赛', 1, '校学生会文艺部', '大学生活动中心报告厅', '2026-12-10 19:00:00', '2026-12-10 21:30:00',
        '2026-12-08 18:00:00', 30, '面向全校师生的歌唱比赛，选手可个人或组合参赛，现场评委打分评奖。', 'PUBLISHED', 1),
       ('人工智能科创讲座', 2, '计算机学院', '教学楼 A 座 101', '2026-12-05 14:30:00', '2026-12-05 16:30:00',
        '2026-12-04 23:59:00', 120, '邀请企业工程师讲解大模型应用开发与校园科创项目选题思路。', 'PUBLISHED', 1),
       ('社区公益志愿行', 3, '青年志愿者协会', '光明社区党群服务中心', '2026-12-12 09:00:00', '2026-12-12 12:00:00',
        '2026-12-10 20:00:00', 25, '走进社区开展敬老帮扶与环保宣传，记录志愿服务时长。', 'PUBLISHED', 1),
       ('户外素质拓展训练营', 4, '校团委体育部', '学校操场东侧拓展区', '2026-12-15 15:00:00', '2026-12-15 18:00:00',
        '2026-12-13 23:59:00', 40, '团队协作素质拓展项目，含破冰、协作闯关与总结分享。', 'PUBLISHED', 1);


-- 补充演示活动
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('校园篮球三人篮球赛',1,'校体育部','校体育馆','2026-12-12 14:00:00','2026-12-12 17:00:00','2026-12-11 20:00:00',24,'三人一组，半场篮球对抗，现场抽签分组，冠军队伍颁发奖品与荣誉证书。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('羽毛球单打交流赛',1,'羽毛球协会','校羽毛球馆','2026-12-18 09:00:00','2026-12-18 12:00:00','2026-12-17 18:00:00',16,'单打循环淘汰赛，面向全体在校学生，提供场地用球，自备运动装备。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('大学生程序设计竞赛集训',2,'计算机学院','实验楼机房 A201','2026-12-08 18:30:00','2026-12-08 20:30:00','2026-12-07 22:00:00',40,'围绕算法基础、数据结构与经典题目的集中训练，为校级程序设计竞赛做准备。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('考研经验分享会',2,'研究生院','教学楼 B 座 203','2026-12-15 19:00:00','2026-12-15 21:00:00','2026-12-14 22:00:00',100,'邀请上岸学长学姐分享择校规划、复习节奏与面试经验，现场开放提问环节。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('图书馆整理志愿活动',3,'图书馆志愿者队','校图书馆三层阅览区','2026-12-06 14:00:00','2026-12-06 16:00:00','2026-12-05 20:00:00',15,'协助馆员进行图书归架、阅览区整理与读者引导，志愿时长可计入第二课堂。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('社区环保宣传日',3,'青年志愿者协会','光明社区广场','2026-12-19 09:30:00','2026-12-19 11:30:00','2026-12-18 18:00:00',20,'走进社区开展垃圾分类宣传与环保知识讲解，发放宣传手册，集体乘车往返。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('企业参访——互联网公司专场',4,'校就业指导中心','高新区科技园','2026-12-22 13:30:00','2026-12-22 17:00:00','2026-12-20 18:00:00',30,'走进知名互联网企业参观办公环境，与HR和技术员工交流岗位需求与职业发展。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('职场简历与面试工作坊',4,'校就业指导中心','教学楼 C 座 105','2026-12-10 15:00:00','2026-12-10 17:00:00','2026-12-09 20:00:00',35,'讲解简历撰写要点与常见面试问题，进行模拟面试与一对一简历点评。',NULL,'CLOSED',1,NOW(),NOW());



-- 补充演示报名记录（按标题/用户名关联）
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-23 09:10:00','2026-11-23 15:20:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='wangfang' WHERE a.title='校园十佳歌手大赛';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-23 10:05:00','2026-11-23 16:00:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='人工智能科创讲座';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-23 11:40:00','2026-11-23 17:10:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhangna' WHERE a.title='社区公益志愿行';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-23 13:22:00','2026-11-24 09:00:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='liuqiang' WHERE a.title='户外素质拓展训练营';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-24 08:30:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='chenjing' WHERE a.title='校园篮球三人篮球赛';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-24 09:15:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='yangbo' WHERE a.title='图书馆整理志愿活动';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-23 14:00:00','2026-11-24 10:20:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='zhaolei' WHERE a.title='羽毛球单打交流赛';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-23 15:30:00','2026-11-24 10:40:00',1,'活动时间与课程冲突',NOW() FROM activity a JOIN sys_user u ON u.username='huimin' WHERE a.title='社区环保宣传日';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'CANCELED','2026-11-23 16:10:00',NULL,NULL,'本人取消报名',NOW() FROM activity a JOIN sys_user u ON u.username='wujun' WHERE a.title='大学生程序设计竞赛集训';
INSERT INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-23 17:00:00','2026-11-24 11:00:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='xuqing' WHERE a.title='职场简历与面试工作坊';

-- ===== 扩充演示数据（管理员 / 学生 / 活动 / 报名） =====
-- 新增管理员账号
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('admin3','a5c67589c52a250c6fcf37b3708665bb','王教务','ADMIN','00000002','13800000002','admin3@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('admin4','a5c67589c52a250c6fcf37b3708665bb','刘运维','ADMIN','00000003','13800000003','admin4@campus.edu.cn','ENABLED',NOW(),NOW());

-- 新增学生账号
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('sunyue','8d4c79a058fb7942396a7fcfd61842dc','孙悦','STUDENT','2024112101011','13911021100','sunyue@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('zhoutao','8d4c79a058fb7942396a7fcfd61842dc','周涛','STUDENT','2024112101012','13911021101','zhoutao@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('wuqian','8d4c79a058fb7942396a7fcfd61842dc','吴倩','STUDENT','2024112101013','13911021102','wuqian@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('zhenghao','8d4c79a058fb7942396a7fcfd61842dc','郑浩','STUDENT','2024112101014','13911021103','zhenghao@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('fengxue','8d4c79a058fb7942396a7fcfd61842dc','冯雪','STUDENT','2024112101015','13911021104','fengxue@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('chenlei','8d4c79a058fb7942396a7fcfd61842dc','陈磊','STUDENT','2024112101016','13911021105','chenlei@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('jiangwen','8d4c79a058fb7942396a7fcfd61842dc','蒋雯','STUDENT','2024112101017','13911021106','jiangwen@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('shenpeng','8d4c79a058fb7942396a7fcfd61842dc','沈鹏','STUDENT','2024112101018','13911021107','shenpeng@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('hanxue','8d4c79a058fb7942396a7fcfd61842dc','韩雪','STUDENT','2024112101019','13911021108','hanxue@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('yangfan','8d4c79a058fb7942396a7fcfd61842dc','杨帆','STUDENT','2024112101020','13911021109','yangfan@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('zhulin','8d4c79a058fb7942396a7fcfd61842dc','朱琳','STUDENT','2024112101021','13911021110','zhulin@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('qinhao','8d4c79a058fb7942396a7fcfd61842dc','秦昊','STUDENT','2024112101022','13911021111','qinhao@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('youjia','8d4c79a058fb7942396a7fcfd61842dc','尤佳','STUDENT','2024112101023','13911021112','youjia@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('xunuo','8d4c79a058fb7942396a7fcfd61842dc','许诺','STUDENT','2024112101024','13911021113','xunuo@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('hejing','8d4c79a058fb7942396a7fcfd61842dc','何静','STUDENT','2024112101025','13911021114','hejing@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('guoqiang','8d4c79a058fb7942396a7fcfd61842dc','郭强','STUDENT','2024112101026','13911021115','guoqiang@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('machao','8d4c79a058fb7942396a7fcfd61842dc','马超','STUDENT','2024112101027','13911021116','machao@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('luojing','8d4c79a058fb7942396a7fcfd61842dc','罗静','STUDENT','2024112101028','13911021117','luojing@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('gaoxiang','8d4c79a058fb7942396a7fcfd61842dc','高翔','STUDENT','2024112101029','13911021118','gaoxiang@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('linduo','8d4c79a058fb7942396a7fcfd61842dc','林朵','STUDENT','2024112101030','13911021119','linduo@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('xuning','8d4c79a058fb7942396a7fcfd61842dc','徐宁','STUDENT','2024112101031','13911021120','xuning@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('panyue','8d4c79a058fb7942396a7fcfd61842dc','潘越','STUDENT','2024112101032','13911021121','panyue@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('donghao','8d4c79a058fb7942396a7fcfd61842dc','董浩','STUDENT','2024112101033','13911021122','donghao@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('yuanyuan','8d4c79a058fb7942396a7fcfd61842dc','袁媛','STUDENT','2024112101034','13911021123','yuanyuan@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('cuijian','8d4c79a058fb7942396a7fcfd61842dc','崔健','STUDENT','2024112101035','13911021124','cuijian@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('suqing','8d4c79a058fb7942396a7fcfd61842dc','苏晴','STUDENT','2024112101036','13911021125','suqing@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('fanwei','8d4c79a058fb7942396a7fcfd61842dc','范伟','STUDENT','2024112101037','13911021126','fanwei@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('penglei','8d4c79a058fb7942396a7fcfd61842dc','彭蕾','STUDENT','2024112101038','13911021127','penglei@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('lvming','8d4c79a058fb7942396a7fcfd61842dc','吕明','STUDENT','2024112101039','13911021128','lvming@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('yaoyuan','8d4c79a058fb7942396a7fcfd61842dc','姚远','STUDENT','2024112101040','13911021129','yaoyuan@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('luxiao','8d4c79a058fb7942396a7fcfd61842dc','卢晓','STUDENT','2024112101041','13911021130','luxiao@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('duning','8d4c79a058fb7942396a7fcfd61842dc','杜宁','STUDENT','2024112101042','13911021131','duning@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('jiabin','8d4c79a058fb7942396a7fcfd61842dc','贾斌','STUDENT','2024112101043','13911021132','jiabin@campus.edu.cn','ENABLED',NOW(),NOW());
INSERT INTO sys_user(username,password,real_name,role,student_no,phone,email,status,create_time,update_time) VALUES('jiangyu','8d4c79a058fb7942396a7fcfd61842dc','江雨','STUDENT','2024112101044','13911021133','jiangyu@campus.edu.cn','ENABLED',NOW(),NOW());

-- 新增活动
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('校园冬季马拉松健康跑',1,'校体育部','学校环形跑道','2027-01-09 08:30:00','2027-01-09 11:30:00','2027-01-07 22:00:00',60,'5 公里健康跑与 10 公里竞速跑两个组别，完赛发放纪念奖牌，沿途设三个补给点。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('迎新文艺晚会',1,'校学生会文艺部','大学生活动中心剧场','2026-12-28 19:00:00','2026-12-28 21:30:00','2026-12-26 20:00:00',150,'歌舞、话剧、器乐与社团联合演出，凭报名记录入场，设最佳节目人气投票。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('摄影社团户外采风',1,'摄影协会','呼和浩特市大青山','2026-12-20 09:00:00','2026-12-20 16:00:00','2026-12-18 20:00:00',25,'组织户外风光与人文纪实拍摄，指导构图与后期，优秀作品在校内展出。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('羽毛球双打联赛',1,'羽毛球协会','校羽毛球馆','2027-01-16 09:00:00','2027-01-16 17:00:00','2027-01-14 20:00:00',32,'自由组队报名双打，小组循环加淘汰赛制，取前三名颁发奖杯与奖品。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('Web 前端技术沙龙',2,'计算机学院','实验楼机房 A302','2026-12-11 18:30:00','2026-12-11 20:00:00','2026-12-10 22:00:00',45,'围绕 Vue3 与响应式布局展开实操分享，现场演示组件化开发流程。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('Python 数据分析工作坊',2,'数据科学社团','实验楼机房 A201','2026-12-23 18:00:00','2026-12-23 20:30:00','2026-12-22 20:00:00',50,'Pandas 数据清洗与可视化实战，自带笔记本可现场跟练。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('大学生数学建模竞赛宣讲会',2,'数学与统计学院','教学楼 B 座 301','2026-12-05 15:00:00','2026-12-05 17:00:00','2026-12-04 20:00:00',80,'往年获奖队伍经验分享，讲解赛题类型、分工与论文写作规范。',NULL,'CLOSED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('学术论文写作与投稿指导',2,'研究生院','图书馆学术报告厅','2027-01-08 14:30:00','2027-01-08 16:30:00','2027-01-07 20:00:00',90,'从选题、文献综述到期刊选择与投稿流程的系统讲解，适合有科研意向的同学。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('敬老院探访志愿服务',3,'青年志愿者协会','玉泉区敬老院','2026-12-13 09:00:00','2026-12-13 12:00:00','2026-12-11 20:00:00',20,'陪伴老人聊天、整理居室、表演小型节目，志愿时长计入第二课堂。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('校园环保义卖市集',3,'环保志愿者队','学校中心广场','2026-12-26 10:00:00','2026-12-26 16:00:00','2026-12-24 20:00:00',40,'闲置物品义卖与环保手工作品展示，义卖所得捐入校园公益基金。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('支教经验分享与寒假招募',3,'支教协会','教学楼 C 座 201','2026-12-07 19:00:00','2026-12-07 21:00:00','2026-12-06 20:00:00',60,'往届支教队员分享一线经历，介绍寒假支教点与报名筛选流程。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('创新创业项目路演',4,'校创新创业中心','众创空间路演厅','2026-12-29 13:30:00','2026-12-29 17:30:00','2026-12-27 20:00:00',50,'十支学生创业团队现场路演，投资人评委现场点评并给出孵化建议。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('职业规划一对一咨询',4,'校就业指导中心','大学生服务中心 305','2027-01-12 09:00:00','2027-01-12 17:00:00','2027-01-10 20:00:00',30,'职业测评解读与简历诊断，每位学生 30 分钟一对一咨询。',NULL,'PUBLISHED',1,NOW(),NOW());
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time) VALUES('寒假社会实践出征仪式',4,'校团委','大学生活动中心报告厅','2027-01-18 15:00:00','2027-01-18 17:00:00','2027-01-16 20:00:00',120,'社会实践队伍集中出征，发布实践任务书与安全须知，发放实践物资。',NULL,'PUBLISHED',1,NOW(),NOW());

-- 新增报名记录（按活动标题 + 用户名关联）
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-04 12:50:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='student' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-09-20 22:30:00','2026-09-22 03:30:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='yangfan' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-24 18:15:00','2026-10-25 15:15:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='luojing' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-11 20:20:00','2026-10-12 09:20:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='cuijian' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-26 13:00:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='fengxue' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-21 17:50:00','2026-11-22 07:50:00',1,'重复报名已驳回',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-08 14:50:00','2026-10-08 22:50:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-24 18:20:00','2026-11-25 05:20:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='hejing' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-22 14:15:00','2026-09-23 10:15:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='sunyue' WHERE a.title='校园十佳歌手大赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-03 13:10:00','2026-09-04 15:10:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiangyu' WHERE a.title='人工智能科创讲座';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-09 20:45:00','2026-11-10 11:45:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='luxiao' WHERE a.title='人工智能科创讲座';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-14 15:50:00','2026-09-15 17:50:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='luojing' WHERE a.title='人工智能科创讲座';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-04 17:15:00','2026-11-05 19:15:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhoutao' WHERE a.title='人工智能科创讲座';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-04 08:45:00','2026-10-05 07:45:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='gaoxiang' WHERE a.title='人工智能科创讲座';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-19 08:00:00','2026-09-19 10:00:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='fanwei' WHERE a.title='人工智能科创讲座';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-04 08:00:00','2026-10-05 06:00:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='shenpeng' WHERE a.title='人工智能科创讲座';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-26 09:00:00','2026-10-27 09:00:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiangwen' WHERE a.title='社区公益志愿行';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-28 11:40:00','2026-11-29 12:40:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='penglei' WHERE a.title='社区公益志愿行';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-13 18:45:00','2026-11-14 23:45:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='qinhao' WHERE a.title='社区公益志愿行';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-15 13:00:00','2026-11-16 16:00:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='suqing' WHERE a.title='社区公益志愿行';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-18 10:45:00','2026-10-18 17:45:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='youjia' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-12 18:15:00','2026-11-13 03:15:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiabin' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-24 18:45:00','2026-10-25 14:45:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhaolei' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-24 20:45:00','2026-11-26 00:45:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='wangfang' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-24 11:40:00','2026-10-24 13:40:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='qinhao' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-18 19:15:00','2026-09-19 16:15:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='suqing' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-27 09:45:00','2026-11-28 03:45:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhangna' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-16 19:40:00','2026-11-17 07:40:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='hejing' WHERE a.title='户外素质拓展训练营';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-14 22:10:00','2026-11-15 17:10:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='penglei' WHERE a.title='校园篮球三人篮球赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-04 15:50:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='chenjing' WHERE a.title='校园篮球三人篮球赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-03 18:15:00','2026-11-04 03:15:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='youjia' WHERE a.title='校园篮球三人篮球赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-03 11:40:00','2026-11-04 04:40:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiangyu' WHERE a.title='校园篮球三人篮球赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-25 17:10:00','2026-11-26 04:10:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhulin' WHERE a.title='校园篮球三人篮球赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-17 11:10:00','2026-11-17 21:10:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='zhoutao' WHERE a.title='校园篮球三人篮球赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-05 21:10:00','2026-10-06 17:10:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='chenlei' WHERE a.title='校园篮球三人篮球赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-12 08:30:00','2026-11-12 10:30:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhulin' WHERE a.title='羽毛球单打交流赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-16 13:00:00','2026-10-17 09:00:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='panyue' WHERE a.title='羽毛球单打交流赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-19 18:40:00','2026-10-20 20:40:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='羽毛球单打交流赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-21 11:45:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='大学生程序设计竞赛集训';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-20 22:45:00','2026-09-21 21:45:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='大学生程序设计竞赛集训';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-02 14:15:00','2026-11-03 07:15:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='qinhao' WHERE a.title='大学生程序设计竞赛集训';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-02 12:30:00','2026-11-03 16:30:00',1,'活动时间与课程冲突',NOW() FROM activity a JOIN sys_user u ON u.username='yangbo' WHERE a.title='大学生程序设计竞赛集训';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-26 11:20:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='panyue' WHERE a.title='大学生程序设计竞赛集训';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-26 19:50:00','2026-10-27 06:50:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='machao' WHERE a.title='大学生程序设计竞赛集训';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-19 15:10:00','2026-11-19 17:10:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='wuqian' WHERE a.title='大学生程序设计竞赛集训';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-16 22:30:00','2026-10-18 00:30:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhaolei' WHERE a.title='考研经验分享会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-10 17:50:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='duning' WHERE a.title='考研经验分享会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-21 15:15:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='xuning' WHERE a.title='考研经验分享会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-01 13:45:00','2026-11-01 20:45:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='yuanyuan' WHERE a.title='考研经验分享会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-06 11:10:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='luxiao' WHERE a.title='考研经验分享会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-28 17:20:00','2026-10-29 22:20:00',1,'重复报名已驳回',NOW() FROM activity a JOIN sys_user u ON u.username='duning' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-12 18:30:00','2026-09-12 21:30:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='guoqiang' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-07 12:50:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='jiangwen' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-22 16:30:00','2026-09-23 00:30:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='hejing' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-12 08:00:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='yaoyuan' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-17 20:10:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='luxiao' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-13 17:15:00','2026-09-14 03:15:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='luojing' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-07 12:50:00','2026-11-08 10:50:00',1,'重复报名已驳回',NOW() FROM activity a JOIN sys_user u ON u.username='youjia' WHERE a.title='图书馆整理志愿活动';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-01 13:40:00','2026-10-02 13:40:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='panyue' WHERE a.title='社区环保宣传日';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-27 18:20:00','2026-11-28 08:20:00',1,'活动时间与课程冲突',NOW() FROM activity a JOIN sys_user u ON u.username='fanwei' WHERE a.title='社区环保宣传日';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-02 08:00:00','2026-09-02 16:00:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='社区环保宣传日';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-15 15:30:00','2026-10-16 13:30:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhoutao' WHERE a.title='社区环保宣传日';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-14 18:40:00','2026-11-15 19:40:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='xunuo' WHERE a.title='社区环保宣传日';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-24 20:10:00','2026-11-25 16:10:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='guoqiang' WHERE a.title='企业参访——互联网公司专场';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-09 18:50:00','2026-09-10 23:50:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='liuqiang' WHERE a.title='企业参访——互联网公司专场';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-07 08:30:00','2026-11-07 14:30:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='xuning' WHERE a.title='企业参访——互联网公司专场';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'CANCELED','2026-11-16 19:50:00',NULL,NULL,'临时有事，取消报名',NOW() FROM activity a JOIN sys_user u ON u.username='yaoyuan' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-09 18:40:00','2026-10-10 11:40:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='cuijian' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-09 20:40:00','2026-11-10 06:40:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='xunuo' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-07 18:45:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='fanwei' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-22 09:40:00','2026-11-23 02:40:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-05 21:00:00','2026-09-06 13:00:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='penglei' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-06 10:20:00','2026-11-07 12:20:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhangna' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-11 15:40:00','2026-11-12 11:40:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='lvming' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-04 08:10:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='hejing' WHERE a.title='职场简历与面试工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-23 12:15:00','2026-10-23 22:15:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='yuanyuan' WHERE a.title='校园冬季马拉松健康跑';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'CANCELED','2026-10-08 14:10:00',NULL,NULL,'本人取消报名',NOW() FROM activity a JOIN sys_user u ON u.username='chenlei' WHERE a.title='校园冬季马拉松健康跑';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-24 12:20:00','2026-09-25 04:20:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='luxiao' WHERE a.title='校园冬季马拉松健康跑';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-24 22:30:00','2026-10-25 09:30:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='yangbo' WHERE a.title='校园冬季马拉松健康跑';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-09-24 10:45:00','2026-09-24 21:45:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='penglei' WHERE a.title='校园冬季马拉松健康跑';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-13 09:30:00','2026-11-13 22:30:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='校园冬季马拉松健康跑';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-05 14:20:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='jiabin' WHERE a.title='迎新文艺晚会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-07 18:30:00','2026-09-08 19:30:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='shenpeng' WHERE a.title='迎新文艺晚会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-27 18:20:00','2026-10-28 00:20:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='hejing' WHERE a.title='迎新文艺晚会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-04 12:40:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='machao' WHERE a.title='迎新文艺晚会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-01 22:20:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-21 20:50:00','2026-09-23 02:50:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='lvming' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-18 12:50:00','2026-11-19 03:50:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='xunuo' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-26 12:10:00','2026-10-26 21:10:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-22 13:45:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='huimin' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-08 16:10:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='youjia' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-26 14:15:00','2026-10-26 18:15:00',1,'报名信息不完整',NOW() FROM activity a JOIN sys_user u ON u.username='wangfang' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-25 09:30:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='yangbo' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-02 20:50:00','2026-11-03 00:50:00',1,'报名信息不完整',NOW() FROM activity a JOIN sys_user u ON u.username='zhangna' WHERE a.title='摄影社团户外采风';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-02 19:50:00','2026-11-03 14:50:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-03 19:10:00','2026-10-04 16:10:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'CANCELED','2026-11-13 22:50:00',NULL,NULL,'临时有事，取消报名',NOW() FROM activity a JOIN sys_user u ON u.username='huimin' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-24 17:10:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='zhenghao' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-20 14:10:00','2026-11-21 01:10:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhoutao' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-22 08:45:00','2026-11-22 19:45:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='liuqiang' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-27 13:20:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='duning' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-07 16:30:00','2026-11-08 18:30:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhulin' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-13 13:00:00','2026-09-14 14:00:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='chenjing' WHERE a.title='羽毛球双打联赛';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-01 11:45:00','2026-09-01 13:45:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiangwen' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-11 12:10:00','2026-10-12 09:10:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='gaoxiang' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-11 11:15:00','2026-09-11 18:15:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiangyu' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-23 08:45:00','2026-11-24 01:45:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhulin' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-20 08:45:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='wuqian' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-05 16:00:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='panyue' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-13 22:40:00','2026-11-14 06:40:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhenghao' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-06 19:40:00','2026-10-07 17:40:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='yaoyuan' WHERE a.title='Web 前端技术沙龙';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-12 21:15:00','2026-11-14 01:15:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='linduo' WHERE a.title='Python 数据分析工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-03 21:20:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='yaoyuan' WHERE a.title='Python 数据分析工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-03 12:00:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='fanwei' WHERE a.title='Python 数据分析工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-01 17:00:00','2026-11-01 19:00:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='luxiao' WHERE a.title='Python 数据分析工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-25 11:45:00','2026-10-26 09:45:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='huimin' WHERE a.title='Python 数据分析工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-03 19:00:00','2026-11-04 10:00:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='qinhao' WHERE a.title='Python 数据分析工作坊';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-19 08:30:00','2026-11-19 18:30:00',1,'重复报名已驳回',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-05 21:30:00','2026-11-06 00:30:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='guoqiang' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-16 20:15:00','2026-10-17 00:15:00',1,'活动时间与课程冲突',NOW() FROM activity a JOIN sys_user u ON u.username='yangbo' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-16 16:10:00','2026-11-17 02:10:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhoutao' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-05 11:40:00','2026-09-06 00:40:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='wujun' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-09-17 12:40:00','2026-09-17 17:40:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='xuqing' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-18 17:15:00','2026-10-19 12:15:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='zhangna' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-24 12:15:00','2026-11-24 17:15:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='machao' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-08 21:40:00','2026-10-09 10:40:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='luxiao' WHERE a.title='大学生数学建模竞赛宣讲会';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-17 22:40:00','2026-10-18 02:40:00',1,'报名信息不完整',NOW() FROM activity a JOIN sys_user u ON u.username='shenpeng' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-10-08 13:20:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='xunuo' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-21 22:10:00','2026-09-23 04:10:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='wujun' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-12 12:15:00','2026-11-13 18:15:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='luxiao' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-13 19:10:00','2026-10-13 23:10:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='lvming' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-26 19:10:00','2026-11-27 03:10:00',1,'报名信息不完整',NOW() FROM activity a JOIN sys_user u ON u.username='youjia' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-27 15:30:00','2026-11-28 07:30:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='student' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-08 16:20:00','2026-10-09 10:20:00',1,'活动时间与课程冲突',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-08 17:00:00','2026-11-09 00:00:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='linduo' WHERE a.title='学术论文写作与投稿指导';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-14 15:10:00','2026-10-15 19:10:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='liwei' WHERE a.title='敬老院探访志愿服务';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-25 15:40:00','2026-10-26 17:40:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='student' WHERE a.title='敬老院探访志愿服务';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-08 11:40:00','2026-11-09 05:40:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhenghao' WHERE a.title='敬老院探访志愿服务';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-09 14:00:00','2026-11-10 08:00:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='guoqiang' WHERE a.title='敬老院探访志愿服务';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-27 19:10:00','2026-10-29 01:10:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='liuqiang' WHERE a.title='敬老院探访志愿服务';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-22 09:50:00','2026-11-23 15:50:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='zhulin' WHERE a.title='敬老院探访志愿服务';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-20 21:15:00','2026-11-21 02:15:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiabin' WHERE a.title='校园环保义卖市集';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-28 18:00:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='hanxue' WHERE a.title='校园环保义卖市集';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-09 18:45:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='wuqian' WHERE a.title='校园环保义卖市集';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-08 15:15:00','2026-10-09 02:15:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='yangfan' WHERE a.title='校园环保义卖市集';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-09-15 19:50:00','2026-09-16 10:50:00',1,'报名信息不完整',NOW() FROM activity a JOIN sys_user u ON u.username='huimin' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-09 21:45:00','2026-10-10 04:45:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='hanxue' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-26 21:15:00','2026-09-28 01:15:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='wuqian' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-01 15:20:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='linduo' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-06 15:00:00','2026-10-07 07:00:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='duning' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'CANCELED','2026-09-07 09:40:00',NULL,NULL,'本人取消报名',NOW() FROM activity a JOIN sys_user u ON u.username='chenjing' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-10 18:15:00','2026-10-10 21:15:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='fengxue' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-12 14:10:00','2026-11-13 20:10:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='guoqiang' WHERE a.title='支教经验分享与寒假招募';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-09 17:20:00','2026-11-10 22:20:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiabin' WHERE a.title='创新创业项目路演';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-28 18:50:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='xunuo' WHERE a.title='创新创业项目路演';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-08 10:00:00','2026-10-09 12:00:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhenghao' WHERE a.title='创新创业项目路演';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-14 08:00:00','2026-10-14 11:00:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='duning' WHERE a.title='创新创业项目路演';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-08 14:00:00','2026-10-09 12:00:00',1,'材料齐全，审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='创新创业项目路演';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-04 19:15:00','2026-10-05 21:15:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='yuanyuan' WHERE a.title='创新创业项目路演';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-05 09:45:00','2026-10-05 16:45:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='chenjing' WHERE a.title='创新创业项目路演';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-06 08:00:00','2026-10-07 04:00:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='huimin' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-07 11:20:00','2026-11-08 01:20:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='suqing' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-15 10:45:00','2026-10-16 10:45:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='cuijian' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-07 16:00:00','2026-09-07 18:00:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='chenjing' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'CANCELED','2026-10-16 22:00:00',NULL,NULL,'本人取消报名',NOW() FROM activity a JOIN sys_user u ON u.username='student' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-11-14 14:40:00','2026-11-15 16:40:00',1,'审核通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhulin' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-25 17:30:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='yuanyuan' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-10-22 16:30:00','2026-10-23 07:30:00',1,'已确认，通过',NOW() FROM activity a JOIN sys_user u ON u.username='jiangyu' WHERE a.title='职业规划一对一咨询';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-27 19:40:00','2026-11-28 03:40:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='fanwei' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-09-10 21:20:00','2026-09-12 02:20:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='liuqiang' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-19 08:40:00','2026-11-20 12:40:00',1,'报名信息不完整',NOW() FROM activity a JOIN sys_user u ON u.username='guoqiang' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-10-20 22:20:00','2026-10-21 11:20:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='donghao' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-11-27 15:40:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='xuqing' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'PENDING','2026-09-07 17:50:00',NULL,NULL,NULL,NOW() FROM activity a JOIN sys_user u ON u.username='wujun' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'APPROVED','2026-09-10 22:15:00','2026-09-11 05:15:00',1,'符合报名条件，通过',NOW() FROM activity a JOIN sys_user u ON u.username='zhangna' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-11-02 19:00:00','2026-11-02 23:00:00',1,'名额已满',NOW() FROM activity a JOIN sys_user u ON u.username='yangbo' WHERE a.title='寒假社会实践出征仪式';
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,apply_time,review_time,reviewer_id,remark,create_time) SELECT a.id,u.id,'REJECTED','2026-09-21 13:40:00','2026-09-21 19:40:00',1,'不符合活动参与要求',NOW() FROM activity a JOIN sys_user u ON u.username='zhenghao' WHERE a.title='寒假社会实践出征仪式';


-- =============================================================
-- 阶段五增量：活动参与决策与运营能力（冲突检测 / 候补队列 / 签到核销 / 推荐 / 漏斗）
-- =============================================================

-- 1) 补充两场已结束活动，用于形成真实的「报名→通过→到场」漏斗数据
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time,view_count) VALUES('校园羽毛球热身赛',1,'羽毛球协会','校羽毛球馆','2026-11-08 09:00:00','2026-11-08 12:00:00','2026-11-06 20:00:00',30,'面向全校的羽毛球热身交流赛，按水平分组对抗，赛后进行技术点评与合影。',NULL,'CLOSED',1,'2026-10-28 10:00:00','2026-11-09 09:00:00',186);
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time,view_count) VALUES('编程马拉松热身赛',2,'计算机学院','实验楼机房 A301','2026-11-15 13:00:00','2026-11-15 18:00:00','2026-11-13 22:00:00',40,'五人一队完成一组校园场景小程序开发，现场评审功能完整度与创意，优胜队伍进入校赛。',NULL,'CLOSED',1,'2026-11-02 09:30:00','2026-11-16 10:00:00',241);

-- 2) 已结束活动的报名与到场记录（签到在下一段统一按比例回填，形成真实漏斗落差）
INSERT IGNORE INTO activity_registration(activity_id,user_id,status,checked_in,apply_time,review_time,reviewer_id,remark,create_time)
SELECT a.id,u.id,'APPROVED',0,'2026-11-01 10:20:00','2026-11-02 15:40:00',1,'审核通过',NOW()
FROM activity a JOIN sys_user u ON u.role='STUDENT'
WHERE a.title='校园羽毛球热身赛' AND MOD(u.id,2)=1;

INSERT IGNORE INTO activity_registration(activity_id,user_id,status,checked_in,apply_time,review_time,reviewer_id,remark,create_time)
SELECT a.id,u.id,'APPROVED',0,'2026-11-05 09:10:00','2026-11-06 16:20:00',1,'审核通过',NOW()
FROM activity a JOIN sys_user u ON u.role='STUDENT'
WHERE a.title='编程马拉松热身赛' AND MOD(u.id,2)=1;

-- 已结束活动按约六成比例标记到场，其余为报名后缺席
UPDATE activity_registration r
JOIN activity a ON a.id = r.activity_id
SET r.checked_in = 1
WHERE a.status = 'CLOSED' AND r.status = 'APPROVED' AND MOD(r.id, 3) <> 0;

-- 3) 一场名额报满、带候补队列的活动，用于候补递补演示
INSERT INTO activity(title,category_id,organizer,location,start_time,end_time,signup_deadline,capacity,description,cover_image,status,creator_id,create_time,update_time,view_count) VALUES('校园非遗手作体验工作坊',1,'校学生会文艺部','大学生活动中心 204','2026-12-24 14:00:00','2026-12-24 16:30:00','2026-12-22 20:00:00',20,'邀请非遗传承人指导扎染与剪纸，材料由主办方提供，成品可带走，名额有限。',NULL,'PUBLISHED',1,'2026-11-18 10:00:00','2026-11-20 18:00:00',318);

INSERT IGNORE INTO activity_registration(activity_id,user_id,status,checked_in,apply_time,review_time,reviewer_id,remark,create_time)
SELECT a.id,u.id,'APPROVED',0,'2026-11-19 10:00:00','2026-11-19 18:00:00',1,'审核通过',NOW()
FROM activity a JOIN sys_user u ON u.role='STUDENT'
WHERE a.title='校园非遗手作体验工作坊'
ORDER BY u.id LIMIT 20;

INSERT IGNORE INTO activity_registration(activity_id,user_id,status,queue_no,checked_in,apply_time,review_time,reviewer_id,remark,create_time)
SELECT a.id,u.id,'WAITLIST',1,0,'2026-11-19 20:15:00',NULL,NULL,'名额已满，进入候补队列（第1位）',NOW()
FROM activity a JOIN sys_user u ON u.role='STUDENT'
WHERE a.title='校园非遗手作体验工作坊'
ORDER BY u.id LIMIT 1 OFFSET 20;

INSERT IGNORE INTO activity_registration(activity_id,user_id,status,queue_no,checked_in,apply_time,review_time,reviewer_id,remark,create_time)
SELECT a.id,u.id,'WAITLIST',2,0,'2026-11-20 08:40:00',NULL,NULL,'名额已满，进入候补队列（第2位）',NOW()
FROM activity a JOIN sys_user u ON u.role='STUDENT'
WHERE a.title='校园非遗手作体验工作坊'
ORDER BY u.id LIMIT 1 OFFSET 21;

INSERT IGNORE INTO activity_registration(activity_id,user_id,status,queue_no,checked_in,apply_time,review_time,reviewer_id,remark,create_time)
SELECT a.id,u.id,'WAITLIST',3,0,'2026-11-20 21:05:00',NULL,NULL,'名额已满，进入候补队列（第3位）',NOW()
FROM activity a JOIN sys_user u ON u.role='STUDENT'
WHERE a.title='校园非遗手作体验工作坊'
ORDER BY u.id LIMIT 1 OFFSET 22;

-- 4) 曝光量：按已有报名量给一个合理的浏览基数，作为漏斗第一段
UPDATE activity a SET a.view_count = 26 + MOD(a.id,7) * 18 + (SELECT COUNT(*) FROM activity_registration r WHERE r.activity_id = a.id) * 6;

-- 4.1) 上线时间：把默认 NOW() 的活动分散到过去一个月，避免「所有活动都显示新上线」
UPDATE activity
SET create_time = date_sub(now(), interval (5 + MOD(id, 13) * 4) day)
WHERE status = 'PUBLISHED' AND create_time >= date_sub(now(), interval 1 day);

-- 5) 信用分：给少数账号设置历史行为产生的分值，体现机制存在
UPDATE sys_user SET credit_score = 94 WHERE username IN ('liwei','zhoutao','wangfang');
UPDATE sys_user SET credit_score = 88 WHERE username IN ('huimin','yangfan');
UPDATE sys_user SET credit_score = 96 WHERE username IN ('student','chenjing');

-- 6) 站内通知：候补入队、冲突提醒与系统公告
INSERT INTO sys_notice(user_id,type,title,content,is_read,create_time)
SELECT u.id,'WAITLIST','已进入候补队列','你报名的「校园非遗手作体验工作坊」名额已满，已进入候补队列第3位，有人退出时会自动递补。',0,'2026-11-20 21:06:00'
FROM sys_user u WHERE u.username='duning';

INSERT INTO sys_notice(user_id,type,title,content,is_read,create_time)
SELECT u.id,'SYSTEM','课表冲突提醒','你已报名的「人工智能科创讲座」与「大学生数学建模竞赛宣讲会」时间重叠，请及时处理其中一项。',0,'2026-11-17 09:00:00'
FROM sys_user u WHERE u.username='zhoutao';

INSERT INTO sys_notice(user_id,type,title,content,is_read,create_time)
SELECT u.id,'REVIEW','报名审核通过','你报名的「人工智能科创讲座」已审核通过，请于活动开始前 10 分钟到场签到。',1,'2026-11-23 15:20:00'
FROM sys_user u WHERE u.username='wangfang';
