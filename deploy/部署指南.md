# 校园活动管理系统 · 部署与运行指南

适用环境：Ubuntu 22.04 LTS（2 核 2G 及以上）、JDK 11、MySQL 8.0、Nginx；本地 Windows 环境同样可按本指南运行。

当前版本：V10.0。V10 未新增数据表，数据库结构沿用 V3 脚本；已执行过 V3 迁移的数据库无需再次升级。

## 一、环境要求

| 组件 | 版本要求 | 说明 |
| --- | --- | --- |
| JDK | 11（源码按 Java 8 编译） | 使用 `java -version` 验证 |
| MySQL | 8.0.x | 数据库字符集使用 utf8mb4 |
| Maven | 3.6+ | 仅重新构建源码时需要，直接运行 jar 时可不安装 |
| Nginx | 1.18+ | 反向代理、静态资源转发与 WebSocket 支持 |
| 浏览器 | Chrome / Edge 现代版本 | 前端依赖已本地化，无需访问外部 CDN |

## 二、数据库初始化

### 1. 全新部署

执行随材料提供的 `sql/init.sql`。脚本会自动创建 `campus_activity` 数据库、7 张业务表和演示数据：

```bash
mysql -uroot -p < sql/init.sql
```

也可以先登录 MySQL 后执行：

```sql
SOURCE /opt/campus-activity/sql/init.sql;
```

### 2. 从旧版本升级

如果服务器上已经运行过 V1/V2/V3 早期版本，先备份数据库，再执行幂等升级脚本：

```bash
mysqldump -uroot -p campus_activity > campus_pre_upgrade_$(date +%Y%m%d).sql
mysql -uroot -p campus_activity < sql/upgrade_v3_review_export_schedule.sql
```

该脚本会补充活动评价表、签到时间和开始提醒标记，并清理已下线的模拟定位、动态签到码等实验性结构。脚本通过 `information_schema` 判断字段和表是否存在，可以重复执行。

### 3. 数据库账号（可选但建议）

课程演示可以使用 root 账号。正式部署建议创建独立账号：

```sql
CREATE USER 'campus_app'@'127.0.0.1' IDENTIFIED BY '请替换为强密码';
GRANT SELECT, INSERT, UPDATE, DELETE ON campus_activity.* TO 'campus_app'@'127.0.0.1';
FLUSH PRIVILEGES;
```

## 三、构建与配置

### 1. 构建 jar

在包含 `pom.xml` 的项目根目录执行：

```bash
mvn clean package -DskipTests
```

构建产物为：

```text
target/campus-activity-system-1.0.0.jar
```

如果考核现场不重新构建，可直接使用部署材料中提供的 `campus-activity-system-1.0.0.jar`。

### 2. 修改生产配置

将 `application-prod.yml.example` 复制为 `application-prod.yml`，重点修改数据库地址、账号和密码：

```yaml
spring:
  datasource:
    url: jdbc:mysql://127.0.0.1:3306/campus_activity?useUnicode=true&characterEncoding=utf8&serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true&useSSL=false
    username: campus_app
    password: 请替换为实际密码
```

## 四、systemd 托管

```bash
sudo mkdir -p /opt/campus-activity/sql /opt/campus-activity/logs
sudo cp campus-activity-system-1.0.0.jar /opt/campus-activity/campus-activity.jar
sudo cp application-prod.yml /opt/campus-activity/application-prod.yml
sudo cp sql/init.sql /opt/campus-activity/sql/init.sql
sudo cp campus-activity.service /etc/systemd/system/campus-activity.service

sudo systemctl daemon-reload
sudo systemctl enable --now campus-activity
```

常用命令：

```bash
sudo systemctl status campus-activity
sudo systemctl restart campus-activity
journalctl -u campus-activity -f
ss -ltnp | grep 8080
```

2 核 2G 服务器上 Spring Boot 启动和旧进程停止可能需要 50～60 秒。若重启命令等待时间较长，等待约 1 分钟后重新连接服务器，再使用 `systemctl is-active campus-activity` 和接口请求确认状态。

## 五、Nginx 反向代理与 WebSocket

将 `campus.nginx.conf` 放到 Nginx 配置目录：

```bash
sudo cp campus.nginx.conf /etc/nginx/sites-available/campus.conf
sudo ln -sf /etc/nginx/sites-available/campus.conf /etc/nginx/sites-enabled/campus.conf
sudo nginx -t
sudo systemctl reload nginx
```

配置中的以下内容是 WebSocket 实时通知所必需的：

```nginx
proxy_http_version 1.1;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection $connection_upgrade;
```

云服务器安全组和系统防火墙放行 `22`、`80`、`443`、`8080` 端口。正式环境中 8080 可只允许本机访问，公网仅开放 80 端口。

## 六、部署验证

```bash
curl "http://127.0.0.1:8080/api/activities?size=1"
curl "http://127.0.0.1:8080/api/activities/1/reviews"
```

浏览器访问：

```text
http://服务器公网IP/activities.html
```

当前已部署的演示地址为：

```text
http://8.130.119.50
```

演示账号：

| 角色 | 用户名 | 密码 |
| --- | --- | --- |
| 管理员 | admin | admin123 |
| 学生 | donghao | 123456 |
| 其他学生 | student、wangfang、liwei 等 | 123456 |

## 七、现场演示路径

1. 打开活动列表，展示毛玻璃导航、活动卡片、名额进度和报名倒计时。
2. 使用学生账号登录，展示个性化推荐、时间冲突校验和报名。
3. 使用管理员账号进入报名审核，展示单条审核、批量审核、失败明细和管理端实时动态。
4. 审核通过后，学生页面通过 WebSocket 实时收到通知；名额满后可演示候补和自动递补。
5. 展示“我的报名”中的个人参与画像和 ECharts 图表。
6. 展示签到、活动评价和 Excel 双工作表导出。
7. 如需说明定时任务，可介绍活动开始前 30 分钟提醒和过期活动自动结项逻辑。

## 八、回滚方案

```bash
sudo systemctl stop campus-activity
sudo cp /opt/campus-activity/backup/campus-activity_old.jar \
        /opt/campus-activity/campus-activity.jar
sudo systemctl start campus-activity
```

数据库结构回退使用升级前的 `mysqldump` 备份恢复。

## 九、常见问题

- **80 端口无法访问**：检查 Nginx 状态、云安全组和系统防火墙。
- **接口返回 500 或数据库连接失败**：检查 `application-prod.yml` 账号密码、MySQL 服务和 `campus_activity` 库是否初始化。
- **实时通知不推送**：检查 Nginx 是否传递 `Upgrade`、`Connection` 头，浏览器控制台中 `/ws` 握手状态是否为 101。
- **Excel 无法下载**：确认管理员登录 Cookie 未过期，且请求没有被网关改写为 HTML 登录页。
- **服务器内存不足**：2G 内存建议增加 1～2G swap，并尽量在本地完成 Maven 打包后只上传 jar。
- **页面仍是旧版本**：确认静态资源引用为 `v=10`，强制刷新浏览器缓存或重新部署最新 jar。
