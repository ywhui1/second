# 校园活动管理系统（campus-activity-system）

《2026 软件开发实践》课程期末项目 · 第 3 组

组员：魏泓宇、李蒙、张鑫跃、殷文辉

代码仓库：<https://github.com/ywhui1/second>（`main` 分支）

## 一、项目简介

面向学校活动管理员与学生的 B/S 结构校园活动管理系统，覆盖活动发布、在线报名、
名额与候补管理、报名审核、现场签到核销、站内通知与实时推送、活动评价、
报名数据 Excel 导出、活动开始提醒与自动结项、参与数据统计等完整业务闭环。

## 二、技术栈

- 后端：Java 8 编译 / JDK 11 运行、Spring Boot 2.7、MyBatis、MySQL 8、Maven
- 实时通信：Spring WebSocket（基于 HttpSession 握手鉴权）
- 数据导出：Apache POI（xlsx，报名名单 / 签到记录双工作表）
- 前端：HTML5、Bootstrap 5、jQuery 3、ECharts 5，第三方库已本地化到 `static/vendor`
- 鉴权：Cookie Session（JSESSIONID）+ 登录拦截器 + 管理员权限校验

## 三、目录结构

```
campus-activity-system
├── pom.xml                         # Maven 构建与依赖
├── sql/
│   ├── init.sql                    # 全量初始化脚本（建库建表 + 演示数据）
│   └── upgrade_v3_review_export_schedule.sql  # 旧库升级到 v3（幂等）
└── src/main
    ├── java/com/group3/activity
    │   ├── ActivityApplication.java        # 启动类（含 @EnableScheduling）
    │   ├── common/ config/ interceptor/     # 统一返回、MVC 配置、登录拦截
    │   ├── controller/                     # 控制层接口
    │   ├── service/                        # 业务层（含并发控制、导出、定时任务）
    │   ├── mapper/ entity/                 # MyBatis 接口与实体
    │   ├── ws/                             # WebSocket 会话管理、握手拦截、处理器
    │   └── schedule/                       # 开始提醒、自动结项定时任务
    └── resources
        ├── application.yml                 # 数据库连接等配置
        ├── mapper/                         # MyBatis XML 映射
        └── static/                         # 前端页面、样式、脚本、本地依赖
```

## 四、本地运行步骤

1. 安装 JDK 11（或 JDK 8）、Maven 3.6+、MySQL 8.0；
2. 执行 `sql/init.sql` 初始化数据库（默认库名 `campus_activity`，含演示数据）；
   - 若从旧版本升级，改为执行 `sql/upgrade_v3_review_export_schedule.sql`（可重复执行）；
3. 修改 `src/main/resources/application.yml` 中的数据库用户名、密码；
4. 开发运行：`mvn spring-boot:run`；或打包：`mvn clean package -DskipTests` 后
   `java -jar target/campus-activity-system-1.0.0.jar`；
5. 浏览器访问 <http://localhost:8080/activities.html>。

## 五、默认账号

| 角色 | 用户名 | 密码 |
| --- | --- | --- |
| 管理员 | admin | admin123 |
| 学生 | student、donghao、wangfang 等 | 123456 |

## 六、主要功能

### v3

- **并发报名防超卖**：审核通过与候补递补在数据库行锁内完成名额判断，
  `(activity_id,user_id)` 唯一键防止同一学生重复报名。
- **WebSocket 实时通知**：审核结果、候补递补、活动提醒等落库后即时推送到在线页面，
  离线时仍保留为站内信。
- **活动评价**：审核通过且已签到（或活动已结束）的学生可评分与评论，一人一条、可修改，
  管理员可删除不当评价；活动详情页公开展示均分与评价列表。
- **Excel 导出**：管理员按活动导出“报名名单”“签到记录”两个工作表的 xlsx 文件。
- **定时任务**：活动开始前 30 分钟向已通过学生推送提醒（幂等不重复），
  每小时自动结束已过结束时间的活动。

### v10

- **个人参与画像**：“我的报名”页实时聚合累计报名、通过、签到、签到率与累计参与时长，
  并用 ECharts 展示分类偏好与报名状态分布（`GET /api/my/profile`，无需新增数据表）。
- **批量审核**：审核页可多选待审核记录批量通过/驳回，逐条复用行锁、名额校验与候补递补，
  返回成功数与逐条失败原因（`PUT /api/admin/registrations/batch-review`）。
- **管理端实时动态**：报名、审核、签到事件经 WebSocket 广播给在线管理员，
  审核页动态流即时滚动并合并刷新列表与统计。
- **界面改版**：浅色毛玻璃吸顶导航、靛蓝—青色渐变、卡片与进度动效、
  报名截止倒计时（临近截止红色脉冲）与响应式布局，静态资源版本号为 `v=10`。

## 七、部署材料

- 完整云端部署步骤见 `DEPLOY.md`，`deploy/` 目录提供生产配置示例、systemd 单元、Nginx 配置、依赖清单和现场考核清单。
- 数据库全新部署执行 `sql/init.sql`；旧版本升级执行 `sql/upgrade_v3_review_export_schedule.sql`。V10 未新增数据表，已执行 V3 迁移的数据库无需重复升级。
- 现场可直接运行 `target/campus-activity-system-1.0.0.jar`，默认访问 <http://localhost:8080/activities.html>。

## 八、说明

- 密码采用 MD5 + 固定盐摘要存储，仅用于课程演示，生产环境应替换为 BCrypt；
- 前端依赖已本地化，断网环境也可正常打开页面；
- 详细系统设计、数据库结构、部署说明与小组分工见《校园活动管理系统-项目说明文档.docx》。
