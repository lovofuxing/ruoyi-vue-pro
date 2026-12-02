# 15 课后作业 · 设计

- 票号：ALTA-21
- 多租户口径：一个校区 = 一个租户（`D-02`）；两张表全部 `extends TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；**无校区字段**。

## 1. 表设计

### TBL-30 `edu_homework`

- 说明：课后作业
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，`D-02`）
- DO：`HomeworkDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `lesson_id` | `bigint` | YES | `NULL` | 关联课次；为空表示不绑定课次 |
| `title` | `varchar(100)` | NO | `NULL` | 标题 |
| `content` | `varchar(2000)` | YES | `''` | 内容 |
| `attach_urls` | `varchar(1000)` | YES | `''` | 附件 URL，英文逗号分隔，最多 5 个 |
| `publish_time` | `datetime` | YES | `NULL` | 发布时间；草稿为空 |
| `due_time` | `datetime` | NO | `NULL` | 截止时间 |
| `status` | `tinyint` | NO | `0` | 0 草稿 / 1 已发布 / 2 已截止 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_class_publish` | `tenant_id`, `class_id`, `publish_time` |
| 普通 | `idx_tenant_lesson` | `tenant_id`, `lesson_id` |
| 普通 | `idx_tenant_status_due` | `tenant_id`, `status`, `due_time` |

索引说明：`idx_tenant_class_publish` 服务班级详情页签（`class_id` 等值 + 发布时间倒序）；`idx_tenant_lesson` 服务「按课次查作业」；`idx_tenant_status_due` 服务每日截止任务与状态筛选。三个索引都以 `tenant_id` 前缀，符合 `10-tenant-and-campus.md` 的索引约定。

### TBL-31 `edu_homework_record`

- 说明：作业提交记录
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，`D-02`）
- DO：`HomeworkRecordDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `homework_id` | `bigint` | NO | `NULL` | 作业编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `status` | `tinyint` | NO | `0` | 0 未交 / 1 已交 / 2 已批改 |
| `score` | `decimal(5,1)` | YES | `NULL` | 得分 0–100，`status=2` 时必填 |
| `remark` | `varchar(200)` | YES | `NULL` | 评语 |
| `finish_time` | `datetime` | YES | `NULL` | 完成时间 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_homework_student` | `tenant_id`, `homework_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |

唯一键是并发登记的唯一防线（`AC-15-11`）：两个请求同时插入同一 `(homework_id, student_id)` 时，后到者捕获 `DuplicateKeyException` 并转 `HOMEWORK_RECORD_DUPLICATE` 1_003_015_002。

### 1.1 与 PRD 字段清单逐项对应

| PRD 字段（`prd.md` §4） | 表.列 | 类型一致 | 说明 |
|---|---|---|---|
| `edu_homework.class_id` | `TBL-30.class_id` | 是 | — |
| `edu_homework.lesson_id` | `TBL-30.lesson_id` | 是 | 可空 |
| `edu_homework.title` | `TBL-30.title` | 是 | `varchar(100)` |
| `edu_homework.content` | `TBL-30.content` | 是 | `varchar(2000)` |
| `edu_homework.attach_urls` | `TBL-30.attach_urls` | 是 | `varchar(1000)` |
| `edu_homework.publish_time` | `TBL-30.publish_time` | 是 | 可空 |
| `edu_homework.due_time` | `TBL-30.due_time` | 是 | 非空 |
| `edu_homework.status` | `TBL-30.status` | 是 | 0/1/2 |
| `edu_homework_record.homework_id` | `TBL-31.homework_id` | 是 | — |
| `edu_homework_record.student_id` | `TBL-31.student_id` | 是 | — |
| `edu_homework_record.status` | `TBL-31.status` | 是 | 0/1/2 |
| `edu_homework_record.score` | `TBL-31.score` | 是 | `decimal(5,1)` |
| `edu_homework_record.remark` | `TBL-31.remark` | 是 | `varchar(200)` |
| `edu_homework_record.finish_time` | `TBL-31.finish_time` | 是 | 可空 |

PRD 未列、实现必需的列：审计四列、`deleted`、`tenant_id`（全部继承 `TenantBaseDO` / `BaseDO` 约定，不单独设计）。

## 2. 接口契约

统一约定（与 `04-class`、`05-schedule`、`06-attendance` 一致）：

- `@Valid` 失败统一 `EDU_PARAM_ERROR` 1_003_000_000。
- 租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`。
- 每个接口必须带 `@PreAuthorize("@ss.hasPermission('...')")`。
- 分页入参 `pageNo` 默认 1、`pageSize` 默认 20、上限 100。

### 2.1 `API-147` 作业分页

| 项 | 内容 |
|---|---|
| 路径 | `GET /admin-api/edu/homework/page` |
| 权限点 | `edu:homework:query`（PERM-079） |
| 入参 | `EduHomeworkPageReqVO`：`classId`(Long，可空)、`status`(Integer，可空，0/1/2)、`title`(String，可空，右模糊)、`publishTimeFrom` / `publishTimeTo`(LocalDateTime，可空)、`pageNo`、`pageSize` |
| 出参 | `PageResult<EduHomeworkRespVO>` |
| 错误码 | `EDU_PARAM_ERROR` 1_003_000_000 |
| 说明 | 排序：先草稿（`status = 0`）按 `create_time DESC`，再非草稿按 `publish_time DESC`；`classId` 传了必须存在，否则 `CLASS_NOT_EXISTS` 1_003_005_000 |

`EduHomeworkRespVO` 字段：

| 字段 | 类型 | 来源 |
|---|---|---|
| `id` | Long | `edu_homework.id` |
| `classId` / `className` | Long / String | `edu_homework.class_id` + `edu_class.name` |
| `lessonId` / `lessonDate` | Long / LocalDate | `edu_homework.lesson_id` + `edu_lesson.lesson_date` |
| `title` | String | `edu_homework.title` |
| `content` | String | `edu_homework.content` |
| `attachUrls` | List\<String\> | `attach_urls` 按逗号拆分 |
| `publishTime` / `dueTime` | LocalDateTime | 同名列 |
| `status` | Integer | `edu_homework.status` |
| `expectedCount` | Integer | `COUNT(edu_class_student WHERE class_id = ? AND status = 1)` |
| `submittedCount` | Integer | `COUNT(edu_homework_record WHERE homework_id = ? AND status IN (1,2))` |
| `gradedCount` | Integer | `COUNT(edu_homework_record WHERE homework_id = ? AND status = 2)` |
| `creatorName` | String | `creator` 经 `AdminUserApi#getUserMap` 批量取昵称 |

批量取数约束：本页最多 100 行的 `className`、`lessonDate`、三个人数各用一次 `IN` 批量查询，禁止逐行查询（N+1）。

### 2.2 `API-148` 新增作业

| 项 | 内容 |
|---|---|
| 路径 | `POST /admin-api/edu/homework/create` |
| 权限点 | `edu:homework:publish`（PERM-080） |
| 入参 | `EduHomeworkSaveReqVO`（见 2.9） |
| 出参 | `Long`（新建主键） |
| 错误码 | `EDU_PARAM_ERROR` 1_003_000_000；`CLASS_NOT_EXISTS` 1_003_005_000；`LESSON_NOT_EXISTS` 1_003_006_000 |
| 说明 | 新建即草稿（`status=0`，`publish_time=NULL`）；不生成学员记录行（`D-43`） |

### 2.3 `API-149` 修改作业

| 项 | 内容 |
|---|---|
| 路径 | `PUT /admin-api/edu/homework/update` |
| 权限点 | `edu:homework:publish`（PERM-080） |
| 入参 | `EduHomeworkSaveReqVO`（必须带 `id`） |
| 出参 | `Boolean` |
| 错误码 | `EDU_PARAM_ERROR` 1_003_000_000；`HOMEWORK_NOT_EXISTS` 1_003_015_000；`HOMEWORK_STATUS_INVALID` 1_003_015_001；`CLASS_NOT_EXISTS` 1_003_005_000；`LESSON_NOT_EXISTS` 1_003_006_000 |
| 说明 | 只有 `status=0` 可改（`D-44`）；`class_id` 允许改，改后课次必须属于新班级 |

### 2.4 `API-150` 发布作业

| 项 | 内容 |
|---|---|
| 路径 | `PUT /admin-api/edu/homework/publish?id=` |
| 权限点 | `edu:homework:publish`（PERM-080） |
| 入参 | `id`：Long（Query） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` 1_003_015_000；`HOMEWORK_STATUS_INVALID` 1_003_015_001；`EDU_PARAM_ERROR` 1_003_000_000（`due_time` 不晚于当前时间） |
| 说明 | 并发防线：`UPDATE edu_homework SET status = 1, publish_time = NOW() WHERE id = ? AND status = 0 AND deleted = 0`，影响行数为 0 即返回 `HOMEWORK_STATUS_INVALID` |

### 2.5 `API-151` 删除作业

| 项 | 内容 |
|---|---|
| 路径 | `DELETE /admin-api/edu/homework/delete?id=` |
| 权限点 | `edu:homework:publish`（PERM-080） |
| 入参 | `id`：Long（Query） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` 1_003_015_000；`HOMEWORK_STATUS_INVALID` 1_003_015_001 |
| 说明 | 只有 `status=0` 可删（`D-44`）；逻辑删除，不级联删 `edu_homework_record`（草稿本无记录行） |

### 2.6 `API-152` 提交记录分页

| 项 | 内容 |
|---|---|
| 路径 | `GET /admin-api/edu/homework/record-page?homeworkId=` |
| 权限点 | `edu:homework:query`（PERM-079） |
| 入参 | `EduHomeworkRecordPageReqVO`：`homeworkId`(Long，必填)、`status`(Integer，可空，0/1/2)、`studentName`(String，可空，右模糊)、`pageNo`、`pageSize` |
| 出参 | `PageResult<EduHomeworkRecordRespVO>` |
| 错误码 | `EDU_PARAM_ERROR` 1_003_000_000；`HOMEWORK_NOT_EXISTS` 1_003_015_000 |
| 说明 | 名单 = 当前在读学员 LEFT JOIN 提交记录；未登记行返回 `status=0`、`recordId=null` |

`EduHomeworkRecordRespVO` 字段：`recordId`(Long，未登记为 `null`)、`studentId`、`studentName`、`status`、`score`、`remark`、`finishTime`、`operatorName`（`updater` 经 `AdminUserApi#getUserMap` 批量取）。

名单口径（`D-43`）：

```sql
SELECT cs.student_id, s.name, r.id, r.status, r.score, r.remark, r.finish_time
FROM edu_class_student cs
JOIN edu_student s ON s.id = cs.student_id AND s.deleted = 0
LEFT JOIN edu_homework_record r
       ON r.homework_id = ? AND r.student_id = cs.student_id AND r.deleted = 0
WHERE cs.class_id = ? AND cs.status = 1 AND cs.deleted = 0
```

已退班（`status <> 1`）但有记录行的学员不出现在本页，记录行保留（`RISK-17`）。

### 2.7 `API-153` 登记提交 / 批改

| 项 | 内容 |
|---|---|
| 路径 | `POST /admin-api/edu/homework/record-save` |
| 权限点 | `edu:homework:record`（PERM-081） |
| 入参 | `EduHomeworkRecordSaveReqVO`（见 2.9） |
| 出参 | `Long`（记录主键） |
| 错误码 | `EDU_PARAM_ERROR` 1_003_000_000；`HOMEWORK_NOT_EXISTS` 1_003_015_000；`HOMEWORK_STATUS_INVALID` 1_003_015_001；`HOMEWORK_RECORD_DUPLICATE` 1_003_015_002；`STUDENT_NOT_EXISTS` 1_003_001_000 |
| 说明 | 有 `recordId` 走更新，无则插入（`D-43` 懒创建）；作业 `status=0` 草稿拒绝，返回 `HOMEWORK_STATUS_INVALID` |

状态迁移校验（服务端强制）：

| 原状态 | 目标状态 | 允许 | 附带动作 |
|---|---|---|---|
| 未登记 / 0 未交 | 1 已交 | 是 | `finish_time` 为空时取当前时间 |
| 未登记 / 0 未交 | 2 已批改 | 是 | `score` 必填，`finish_time` 为空时取当前时间 |
| 1 已交 | 2 已批改 | 是 | `score` 必填 |
| 2 已批改 | 1 已交 | 是 | `score` 清空、`remark` 保留 |
| 1 已交 | 0 未交 | 是 | `finish_time` 清空、`score` 清空 |
| 2 已批改 | 0 未交 | 是 | `score`、`finish_time` 清空 |

表中未列出的迁移一律拒绝，返回 `HOMEWORK_STATUS_INVALID` 1_003_015_001。

### 2.8 截止任务

| 项 | 内容 |
|---|---|
| 触发 | `infra_job` 每日 00:10，cron `0 10 0 * * ?` |
| Bean | `eduHomeworkAutoCloseJob`（`yudao-module-edu` 内） |
| 逻辑 | 逐租户 `TenantUtils.execute(tenantId, ...)` 执行 `UPDATE edu_homework SET status = 2 WHERE status = 1 AND due_time < NOW() AND deleted = 0` |
| 失败影响 | 无。所有读接口按 `due_time` 判定展示（`D-45`），任务只负责让 `status` 列与实际一致 |

任务通过 infra 既有 Job 界面注册（数据配置），不改 `yudao-module-infra` 代码。

### 2.9 VO 定义

`EduHomeworkSaveReqVO`：

| 字段 | 类型 | 必填 | 校验 |
|---|---|---|---|
| `id` | Long | 编辑必填 | 存在且 `status=0` |
| `classId` | Long | 是 | 存在、`status <> 3` |
| `lessonId` | Long | 否 | 传了必须是该班课次且 `deleted=0` |
| `title` | String | 是 | 1–100 字符 |
| `content` | String | 否 | ≤2000 字符 |
| `attachUrls` | List\<String\> | 否 | ≤5 个、每个 ≤200 字符、去重后校验 |
| `dueTime` | LocalDateTime | 是 | 晚于当前时间 |

`EduHomeworkRecordSaveReqVO`：

| 字段 | 类型 | 必填 | 校验 |
|---|---|---|---|
| `recordId` | Long | 否 | 传了必须存在且属于该 `homeworkId` |
| `homeworkId` | Long | 是 | 存在且 `status <> 0` |
| `studentId` | Long | 是 | 存在；未传 `recordId` 时必须在该班在读名单内 |
| `status` | Integer | 是 | 0/1/2，迁移必须符合 2.7 的表 |
| `score` | BigDecimal | `status=2` 必填 | 0–100，1 位小数 |
| `remark` | String | 否 | ≤200 字符 |
| `finishTime` | LocalDateTime | 否 | 不晚于当前时间；为空且目标状态为 1/2 时取当前时间 |

## 3. 状态机

### 3.1 作业 `edu_homework.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 草稿 | 1 | 发布 |
| 1 | 已发布 | 2 | 到达 `due_time`，每日任务落库 |
| 2 | 已截止 | — | 终态 |

删除不是状态迁移：只有 0 草稿可逻辑删除（`D-44`）。

### 3.2 提交记录 `edu_homework_record.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 未交 | 1 / 2 | 登记已交 / 直接批改 |
| 1 | 已交 | 2 / 0 | 批改 / 撤销提交 |
| 2 | 已批改 | 1 / 0 | 撤销批改 / 撤销提交 |

## 4. 与其他模块的约束

- **班级**：`class_id` 必须存在；作业不校验班级状态能否布置，只拒绝「已取消」（`status=3`）。已结课（`status=2`）班级允许补录历史作业。
- **课次**：`lesson_id` 只校验「属于该班」，不校验课次状态（已取消课次也允许补录作业）。
- **名单**：只读 `edu_class_student`，不写入；不监听入班 / 退班事件（`D-43`）。
- **用户姓名**：`creator` / `updater` 存的是登录名，展示用昵称经 `AdminUserApi#getUserMap` 批量取；`yudao-module-edu` 依赖 `yudao-module-system-api`，不直接 JOIN `system_users`。
- **文件**：附件走 `/admin-api/infra/file/upload`，本模块只存 URL。
- **课时**：不写 `edu_lesson_consume`，不触发账户变动。

## 5. 非功能

| 项 | 数字 |
|---|---|
| 单租户作业数 | ≤ 30,000（2,000 班 × 每班 15 次） |
| 单租户提交记录 | ≤ 400,000（30,000 × 平均 13 人） |
| 单班作业数 | ≤ 500 |
| `API-147` 分页 | P95 ≤ 500ms、P99 ≤ 800ms（每页 20 行，三个人数一次 `IN` 批量取） |
| `API-152` 分页 | P95 ≤ 500ms、P99 ≤ 800ms（单班 ≤ 500 人，一页 20 行） |
| 写接口 | `API-148` / `API-149` / `API-153` P95 ≤ 300ms、P99 ≤ 500ms；`API-150` / `API-151` P95 ≤ 200ms |
| 并发 | 50 VU × 10 分钟混合读写，错误率 < 0.1%，无 P95 超过上述 2 倍的请求 |
| 截止任务 | 单租户 30,000 行全表更新 ≤ 5s；200 租户串行 ≤ 20 分钟 |

## 6. 禁止改动区

本模块实现只允许新增 `yudao-module-edu/**` 下的文件，下列内容一行都不许改：

- `yudao-framework/**`、`yudao-dependencies/pom.xml`、根 `pom.xml` 的 `<dependencyManagement>`。
- `yudao-module-system/**`、`yudao-module-infra/**`。
- `TenantServiceImpl`、`TenantPackageServiceImpl`。
- `sql/mysql/ruoyi-vue-pro.sql`、`sql/mysql/quartz.sql`。
- `/admin-api/system/**`、`/admin-api/infra/**` 的出入参、错误码、权限码。
- `edu_class`、`edu_class_student`、`edu_lesson`、`edu_lesson_student` 的表结构与既有接口。

允许的三处接线与 `cross/11-boundaries.md` 一致：根 `pom.xml` `<modules>`、`yudao-server/pom.xml` 依赖、`application.yaml` 的 `yudao.edu.*`。本模块不新增 `yudao.edu.*` 配置项（理由见 `docs/architecture/ALTA-21-class-detail/README.md` §7）。

## 7. 建表脚本

见 `sql/ddl.sql`。