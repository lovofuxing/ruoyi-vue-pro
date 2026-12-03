# 15 课后作业 · 设计

- 票号：ALTA-21
- 版本：v4（2026-12-03，Jonny 终裁：作业与班级解耦，`TBL-32 edu_homework_target` 是布置对象的唯一真相，`edu_homework.class_id` 删除；`D-52`）
- 上游需求：`prd.md`（v2）；权限点与菜单登记在 `../cross/02-permissions.md` 与 `../cross/03-menu.md`

## 1. 表设计

### TBL-30 `edu_homework`

课后作业（机构侧布置）。一份作业可布置给 1–20 个班级或指定学员，布置对象存 `TBL-32`（`D-52`）；可关联一次课次。

- 主键 `id`：`bigint` 自增，MyBatis-Plus `IdType.AUTO`。
- DO：`cn.iocoder.yudao.module.edu.dal.dataobject.homework.HomeworkDO extends TenantBaseDO`。
- 多租户与校区字段：`tenant_id`；**没有校区字段**——一校区 = 一个租户（`D-02`），第二个校区由平台新开租户，两租户数据互不可见。

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | 否 | 自增 | 主键 |
| `lesson_id` | `bigint` | 是 | `NULL` | 关联课次 `edu_lesson.id`；填了必须存在，且 `edu_lesson.class_id` 属于该作业的某个班级目标；作业没有班级目标时必须为空 |
| `title` | `varchar(100)` | 否 | — | 标题，去首尾空格后 1–100 字符 |
| `content` | `varchar(2000)` | 是 | `''` | 作业内容，富文本按纯文本存储 |
| `attach_urls` | `varchar(1100)` | 是 | `''` | 附件 URL，英文逗号分隔，最多 5 个，每个 ≤200 字符；最坏 5×200 + 4 个分隔符 = 1004 字符 |
| `publish_time` | `datetime` | 是 | `NULL` | 发布时间；草稿与撤回后为 `NULL` |
| `due_time` | `datetime` | 否 | — | 截止时间，必须晚于创建时刻 |
| `status` | `tinyint` | 否 | `0` | 0 草稿 / 1 已发布 / 2 已截止 |
| `creator` | `varchar(64)` | 是 | `''` | 创建者，框架审计列 |
| `create_time` | `datetime` | 否 | `CURRENT_TIMESTAMP` | 创建时间，框架审计列 |
| `updater` | `varchar(64)` | 是 | `''` | 更新者，框架审计列 |
| `update_time` | `datetime` | 否 | `CURRENT_TIMESTAMP` | 更新时间，框架审计列 |
| `deleted` | `bit(1)` | 否 | `b'0'` | 逻辑删除 |
| `tenant_id` | `bigint` | 否 | `0` | 租户编号，`TenantBaseDO` 维护 |

索引：

| 索引名 | 类型 | 列 | 用途 |
|---|---|---|---|
| `PRIMARY` | 主键 | `id` | — |
| `idx_tenant_lesson` | 普通 | `tenant_id`, `lesson_id` | 按课次查作业 |
| `idx_tenant_status_due` | 普通 | `tenant_id`, `status`, `due_time` | 截止任务扫描 `status = 1 AND due_time < NOW()` |

### TBL-31 `edu_homework_record`

作业-学员记录（应交名单 + 完成情况 + 批改结果）。由**作业发布时**按布置对象展开批量生成 `status = 0` 的行（班级目标取在读学员、指定学员取本人，快照语义，`D-50`），此后学员转班/退班不改变这份作业的应交名单。

- 主键 `id`：`bigint` 自增，`IdType.AUTO`。
- DO：`cn.iocoder.yudao.module.edu.dal.dataobject.homework.HomeworkRecordDO extends TenantBaseDO`。
- 多租户与校区字段：`tenant_id`；**没有校区字段**——一校区 = 一个租户（`D-02`）。

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | 否 | 自增 | 主键 |
| `homework_id` | `bigint` | 否 | — | 作业 `edu_homework.id` |
| `student_id` | `bigint` | 否 | — | 学员 `edu_student.id` |
| `status` | `tinyint` | 否 | `0` | 0 未交 / 1 已交 / 2 已批改 |
| `submit_time` | `datetime` | 是 | `NULL` | 老师标记「已交」的时间；退回未交时清空 |
| `score` | `decimal(5,1)` | 是 | `NULL` | 批改得分 0.0–100.0，一位小数；仅 `status = 2` 有值 |
| `remark` | `varchar(255)` | 是 | `''` | 批改评语；仅 `status = 2` 可填 |
| `creator` | `varchar(64)` | 是 | `''` | 创建者，框架审计列 |
| `create_time` | `datetime` | 否 | `CURRENT_TIMESTAMP` | 创建时间，框架审计列 |
| `updater` | `varchar(64)` | 是 | `''` | 更新者，框架审计列 |
| `update_time` | `datetime` | 否 | `CURRENT_TIMESTAMP` | 更新时间，框架审计列 |
| `deleted` | `bit(1)` | 否 | `b'0'` | 逻辑删除；本模块**不删记录行**，作业删除也不级联（见 `RISK-20`） |
| `tenant_id` | `bigint` | 否 | `0` | 租户编号，`TenantBaseDO` 维护 |

索引：

| 索引名 | 类型 | 列 | 用途 |
|---|---|---|---|
| `PRIMARY` | 主键 | `id` | — |
| `uk_tenant_homework_student` | 唯一 | `tenant_id`, `homework_id`, `student_id`, `deleted` | 同一作业同一学员只有一行；发布补齐时靠它做幂等 |
| `idx_tenant_student` | 普通 | `tenant_id`, `student_id` | 后续「学员维度作业记录」查询 |

`deleted` 进唯一键的取值说明：记录行只在发布时插入、不做逻辑删除，`deleted` 恒为 `b'0'`，唯一键等价于 `(tenant_id, homework_id, student_id)`；保留 `deleted` 列是为与框架逻辑删除字段一致，作业删除不级联删记录（`D-50`、`RISK-20`）。

### TBL-32 `edu_homework_target`

作业布置对象（`D-52`）：一行 = 一个目标。`target_type = 1` 指向班级，`target_type = 2` 指向学员。本表是「作业发给谁」的唯一真相，`edu_homework` 不再保留 `class_id`。

- 主键 `id`：`bigint` 自增，MyBatis-Plus `IdType.AUTO`。
- DO：`cn.iocoder.yudao.module.edu.dal.dataobject.homework.HomeworkTargetDO extends TenantBaseDO`。
- 多租户与校区字段：`tenant_id`；**没有校区字段**——一校区 = 一个租户（`D-02`）。

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | 否 | 自增 | 主键 |
| `homework_id` | `bigint` | 否 | — | 作业 `edu_homework.id` |
| `target_type` | `tinyint` | 否 | — | 1 班级 / 2 学员 |
| `target_id` | `bigint` | 否 | — | `target_type = 1` 指向 `edu_class.id`；`target_type = 2` 指向 `edu_student.id` |
| `creator` | `varchar(64)` | 是 | `''` | 创建者，框架审计列 |
| `create_time` | `datetime` | 否 | `CURRENT_TIMESTAMP` | 创建时间，框架审计列 |
| `updater` | `varchar(64)` | 是 | `''` | 更新者，框架审计列 |
| `update_time` | `datetime` | 否 | `CURRENT_TIMESTAMP` | 更新时间，框架审计列 |
| `deleted` | `bit(1)` | 否 | `b'0'` | 逻辑删除 |
| `tenant_id` | `bigint` | 否 | `0` | 租户编号，`TenantBaseDO` 维护 |

索引：

| 索引名 | 类型 | 列 | 用途 |
|---|---|---|---|
| `PRIMARY` | 主键 | `id` | — |
| `uk_tenant_homework_target` | 唯一 | `tenant_id`, `homework_id`, `target_type`, `target_id`, `deleted` | 同一作业同一目标只有一行；发布展开与修改覆盖靠它做幂等 |
| `idx_tenant_target` | 普通 | `tenant_id`, `target_type`, `target_id` | 按班级/学员反查作业：`API-147` 的 `classId` 过滤、学员维度查作业 |

`deleted` 进唯一键后，`targets` 全量覆盖不能「逻辑删旧行再无条件插新行」：同一目标第二次被移除时会出现两行 `deleted = b'1'` 的同键行，触发唯一键冲突。修改（`API-150`）按差量对齐：交集不动；新集合有、旧集合无且从未出现过的目标 `INSERT`；新集合有、旧集合无但存在 `deleted = b'1'` 行的目标就地复活（`UPDATE deleted = b'0'`）；旧集合有、新集合无的行置 `deleted = b'1'`。同一 `(homework_id, target_type, target_id)` 任意时刻最多一行 `deleted = b'0'` 与一行 `deleted = b'1'`，见 `RISK-21`。

### 1.1 与 PRD 字段清单逐项对应

| PRD 字段（`prd.md` §4.1） | 表列 | 类型一致 | 说明 |
|---|---|---|---|
| `id` | `id` | 是 | — |
| 布置对象（`targets`） | `edu_homework_target.target_type` / `target_id` | 是 | 1–20 项；班级与学员本期不混选 |
| `lesson_id` | `lesson_id` | 是 | 可空 |
| `title` | `title` | 是 | `varchar(100)` |
| `content` | `content` | 是 | `varchar(2000)` |
| `attach_urls` | `attach_urls` | 是 | `varchar(1100)`，逗号分隔，最坏 1004 字符 |
| `publish_time` | `publish_time` | 是 | 可空 |
| `due_time` | `due_time` | 是 | 必填 |
| `status` | `status` | 是 | `tinyint`，三态 |
| `tenant_id` | `tenant_id` | 是 | 租户 |

布置对象（TBL-32）与 PRD §4.3 的对应：`homework_id` / `target_type` / `target_id` / `tenant_id` 逐项一致，多出的 `creator` / `create_time` / `updater` / `update_time` / `deleted` 为框架审计列。

`edu_homework_record`（TBL-31）与 PRD §4.2 的对应：`id` / `homework_id` / `student_id` / `status` / `submit_time` / `score` / `remark` / `tenant_id` 逐项一致，多出的 `creator` / `create_time` / `updater` / `update_time` / `deleted` 为框架审计列。

PRD §4 与本节字段一一对应，无 PRD 有、表中缺的字段；表中多出的 `creator` / `create_time` / `updater` / `update_time` / `deleted` 是 `TenantBaseDO` 与框架审计列，属实现必备、不在 PRD 字段清单内。

## 2. 接口契约

通用约定：

- 路径前缀 `/admin-api/edu/homework`，一个模块一个 Controller（`D-24`）。
- 每个方法必须带 `@PreAuthorize("@ss.hasPermission('...')")`；未标注即登录可访问，本项目不接受。
- 租户由请求头 `tenant-id` 决定，出入参一律不出现 `tenantId`。
- `@Valid` 校验失败统一 `EDU_PARAM_ERROR` `1_003_000_000`。

### 2.1 `API-147` 作业分页

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/page` |
| 方法 | `GET` |
| 权限点 | `edu:homework:query`（`PERM-079`） |
| 入参 | `EduHomeworkPageReqVO`：`classId`（`Long`，可空，语义 = 布置对象包含该班级）、`lessonId`（`Long`，可空）、`status`（`Integer`，可空，取值 0/1/2）、`title`（`String`，可空，≤100，去首尾空格后右模糊，用户输入的 `%` 与 `_` 按字面量转义）、`publishTimeBegin` / `publishTimeEnd`（`LocalDateTime`，可空，闭区间）、`pageNo`（默认 1，≥1）、`pageSize`（默认 20，1–100） |
| 出参 | `EduHomeworkPageRespVO`：`list`（`List<EduHomeworkRespVO>`）、`total`（`Long`）、`summary`（`EduHomeworkSummaryRespVO`，`classId` 为空时为 `null`） |
| 错误码 | `EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 不使用租户条件，`TenantLineInnerInterceptor` 自动追加；`classId` 过滤用 `EXISTS (SELECT 1 FROM edu_homework_target t WHERE t.homework_id = edu_homework.id AND t.target_type = 1 AND t.target_id = #{classId} AND t.deleted = b'0')`，不 JOIN `edu_class`，班级不存在或属他租户时自然返回空分页、不返回 `CLASS_NOT_EXISTS`（列表查询不做存在性校验，存在性只在写接口与详情校验）；排序 `status ASC, COALESCE(publish_time, create_time) DESC, id DESC`（`status = 0` 草稿整体置顶）；`status` 响应按 `due_time` 兜底呈现、`status` 筛选同样按兜底状态生效，见 §2.9；`summary` 一次聚合返回目标包含该班级的全部作业的应交/已交/已批改合计（`D-51`），供班级详情页签顶部展示，不新增汇总接口 |

`EduHomeworkRespVO`（`list` 元素）字段；`EduHomeworkPageRespVO` = `list` + `total` + `summary`：

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | `Long` | 作业编号 |
| `targets` | `List<EduHomeworkTargetRespVO>` | 布置对象，字段见下表 |
| `targetSummary` | `String` | 布置对象摘要，列表「布置对象」列与详情标题使用 |
| `lessonId` | `Long` | 课次编号，可空 |
| `lessonDate` | `LocalDate` | 课次日期 `edu_lesson.lesson_date`，可空 |
| `title` | `String` | 标题 |
| `publishTime` | `LocalDateTime` | 发布时间，可空 |
| `dueTime` | `LocalDateTime` | 截止时间 |
| `status` | `Integer` | 0 草稿 / 1 已发布 / 2 已截止（含读时兜底） |
| `attachCount` | `Integer` | 附件个数 = `attachUrls` 拆分后长度 |
| `expectedCount` | `Integer` | 应交人数 = 该作业 `edu_homework_record` 行数；草稿为 0 |
| `submittedCount` | `Integer` | 已交人数 = `record.status IN (1, 2)` 行数 |
| `gradedCount` | `Integer` | 已批改人数 = `record.status = 2` 行数 |
| `creatorName` | `String` | 布置人，`creator` 经 `AdminUserApi` 取 `system_users.nickname` |
| `createTime` | `LocalDateTime` | 创建时间 |

`EduHomeworkTargetRespVO` 字段：

| 字段 | 类型 | 说明 |
|---|---|---|
| `targetType` | `Integer` | 1 班级 / 2 学员 |
| `targetId` | `Long` | 班级编号或学员编号 |
| `targetName` | `String` | `targetType = 1` 取 `edu_class.name`；`= 2` 取 `edu_student.name` |

`targetSummary` 拼接规则：

| 目标构成 | 取值 |
|---|---|
| 只有 1 个班级 | 该班级名称 |
| 只有 n（n ≥ 2）个班级 | `{首个班级名称} 等 {n} 个班级` |
| 只有 1 名学员 | `1 名学员` |
| 只有 n（n ≥ 2）名学员 | `{n} 名学员` |
| 同时有班级与学员 | `{n} 个班级 + {m} 名学员` |

布置对象名称与布置人姓名禁逐行查询：一次分页先取 20 条作业，用当页 `homeworkId` 集合对 `edu_homework_target` 执行一次 `IN` 查询取全部目标；再按 `target_type = 1` 的 `target_id` 集合查 `edu_class.name`、`target_type = 2` 的 `target_id` 集合查 `edu_student.name`；最后用 `creator` 集合调 `AdminUserApi#getUserMap`。合计 4 次批量查询，与当页条数无关。

统计三列同样禁止逐行查询：对当页的 `homeworkId` 集合执行一次

```sql
SELECT homework_id, COUNT(*) AS expected_count,
       SUM(CASE WHEN status IN (1, 2) THEN 1 ELSE 0 END) AS submitted_count,
       SUM(CASE WHEN status = 2 THEN 1 ELSE 0 END) AS graded_count
FROM edu_homework_record
WHERE tenant_id = ? AND deleted = b'0' AND homework_id IN (...)
GROUP BY homework_id
```

`uk_tenant_homework_student` 的前缀 `(tenant_id, homework_id)` 覆盖该查询。

`EduHomeworkSummaryRespVO` 字段（`classId` 非空时填）：

| 字段 | 类型 | 说明 |
|---|---|---|
| `homeworkCount` | `Long` | 目标包含该班级的作业份数（受同一筛选条件约束） |
| `expectedCount` | `Long` | 累计应交人次 = 记录行数合计 |
| `submittedCount` | `Long` | 累计已交人次 |
| `gradedCount` | `Long` | 累计已批改人次 |

### 2.2 `API-148` 作业详情

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/get` |
| 方法 | `GET` |
| 权限点 | `edu:homework:query`（`PERM-079`） |
| 入参 | `id`（`Long`，必填，`@RequestParam`） |
| 出参 | `EduHomeworkRespVO` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 编辑回显与页签内查看共用；查不到或属他租户统一返回 `HOMEWORK_NOT_EXISTS`，不返回 403（`C-04`） |

`EduHomeworkRespVO` = `EduHomeworkPageRespVO` 全部字段 + `content`（`String`）+ `attachUrls`（`List<String>`）。出参不含 `classId` / `className` / `classStatus`；布置对象一律通过 `targets` 返回。

### 2.3 `API-149` 新增作业

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/create` |
| 方法 | `POST` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |
| 入参 | `EduHomeworkSaveReqVO`（`id` 不传） |
| 出参 | `Long`（新建作业编号） |
| 错误码 | `CLASS_NOT_EXISTS` `1_003_005_000`、`STUDENT_NOT_EXISTS` `1_003_001_000`、`LESSON_NOT_EXISTS` `1_003_006_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 新建即草稿：`status = 0`、`publish_time = NULL`；同事务写 `edu_homework` 与 `edu_homework_target`（1–20 行）；不写任何学员维度数据 |

`EduHomeworkSaveReqVO` 校验：

| 字段 | 校验 |
|---|---|
| `id` | 仅 `update` 使用；`create` 忽略 |
| `targets` | 必填 1–20 项；`targetType` 只允许 1 / 2；同一 `(targetType, targetId)` 不重复；`targetType = 1` 的班级必须存在、`deleted = 0`、`status ≠ 3 已取消`，否则 `CLASS_NOT_EXISTS`；`targetType = 2` 的学员必须存在、`deleted = 0`，否则 `STUDENT_NOT_EXISTS` |
| `lessonId` | 可空；填了必须存在且 `edu_lesson.class_id` 在 `targets` 的班级目标集合内，否则 `LESSON_NOT_EXISTS`；`targets` 内没有班级目标（只发学员）时必须为空，否则 `LESSON_NOT_EXISTS` |
| `title` | 必填，去首尾空格后 1–100 字符 |
| `content` | 可空，≤2000 字符 |
| `attachUrls` | ≤5 个元素，每个非空且 ≤200 字符，元素去重；拼成 `attach_urls` 后长度 ≤1004 字符（5×200 + 4 个英文逗号），列宽 1100 |
| `dueTime` | 必填，且晚于当前时间 |

### 2.4 `API-150` 修改作业

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/update` |
| 方法 | `PUT` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |
| 入参 | `EduHomeworkSaveReqVO`（`id` 必填） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_STATUS_INVALID` `1_003_015_001`、`CLASS_NOT_EXISTS` `1_003_005_000`、`STUDENT_NOT_EXISTS` `1_003_001_000`、`LESSON_NOT_EXISTS` `1_003_006_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 只有 `status = 0` 可改；`status ∈ {1, 2}` 返回 `HOMEWORK_STATUS_INVALID`（要先撤回）。`targets` 全量覆盖，按差量对齐写 `edu_homework_target`（见 §1 TBL-32）；覆盖后 `lessonId` 必须属于新集合中的某个班级目标；作业与 `targets` 同事务提交，任一校验失败整体回滚 |

### 2.5 `API-151` 发布与撤回

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/status` |
| 方法 | `PUT` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |
| 入参 | `EduHomeworkStatusReqVO`：`id`（`Long`，必填）、`status`（`Integer`，必填，取值 1 发布 / 0 撤回） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_STATUS_INVALID` `1_003_015_001`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 发布：`0 → 1`，写 `publish_time = 当前时间`；要求 `due_time > 当前时间`。撤回：`1 → 0`，清空 `publish_time`。`status = 2` 或取值不在 {0,1} 返回 `HOMEWORK_STATUS_INVALID` |

发布在同一事务内执行三步：① 条件更新 `edu_homework`；② 按目标展开学员集合补齐 `edu_homework_record` 行（`INSERT ... SELECT ... WHERE NOT EXISTS`，靠 `uk_tenant_homework_student` 幂等，不删除已有行，`D-50`）；③ 不删除、不重置任何已有记录行的登记与批改结果。草稿新建（`API-149`）与修改（`API-150`）不写记录行。

展开 SQL，一次执行，不在内存里循环目标：

```sql
INSERT INTO edu_homework_record
    (homework_id, student_id, status, submit_time, score, remark,
     creator, create_time, updater, update_time, deleted, tenant_id)
SELECT #{homeworkId}, s.student_id, 0, NULL, NULL, '',
       #{loginUserId}, NOW(), #{loginUserId}, NOW(), b'0', #{tenantId}
FROM (
    SELECT cs.student_id
    FROM edu_homework_target t
    JOIN edu_class_student cs ON cs.class_id = t.target_id
                             AND cs.status = 1
                             AND cs.deleted = b'0'
    WHERE t.homework_id = #{homeworkId}
      AND t.target_type = 1
      AND t.deleted = b'0'
    UNION
    SELECT t.target_id
    FROM edu_homework_target t
    WHERE t.homework_id = #{homeworkId}
      AND t.target_type = 2
      AND t.deleted = b'0'
) s
WHERE NOT EXISTS (
    SELECT 1 FROM edu_homework_record r
    WHERE r.tenant_id = #{tenantId}
      AND r.homework_id = #{homeworkId}
      AND r.student_id = s.student_id
      AND r.deleted = b'0'
)
```

展开口径：`target_type = 1` 取该班 `edu_class_student.status = 1` 且 `deleted = 0` 的 `student_id`；`target_type = 2` 取该 `student_id` 本人，不要求其当前在任何班级。`UNION` 去重，同一学员被多个目标命中只生成一行。`INSERT` 的 `status = 0`、`submit_time` / `score` 为 `NULL`、`remark = ''`。同一作业重复发布（撤回后再次发布）只补齐缺失行，不重置已有登记与批改结果；已退班学员的旧行保留（`RISK-20`）。

发布与撤回共用一条 `UPDATE`：`UPDATE edu_homework SET status = #{target}, publish_time = #{publishTime} WHERE id = #{id} AND status = #{expected} AND deleted = 0`，`affectedRows = 0` 时按「不存在」或「状态已变」区分再抛错。用条件更新而非「先查后改」，并发双击只有一次生效。

### 2.6 `API-152` 删除作业

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/delete` |
| 方法 | `DELETE` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |
| 入参 | `id`（`Long`，必填，`@RequestParam`） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_STATUS_INVALID` `1_003_015_001`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 只有 `status = 0` 可删，逻辑删除 `deleted = 1`；`status ∈ {1, 2}` 返回 `HOMEWORK_STATUS_INVALID`。不级联删除任何表 |

### 2.7 `API-153` 作业记录分页

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/record-page` |
| 方法 | `GET` |
| 权限点 | `edu:homework:query`（`PERM-079`） |
| 入参 | `EduHomeworkRecordPageReqVO`：`homeworkId`（`Long`，必填）、`status`（`Integer`，可空，取值 0/1/2）、`pageNo`（默认 1，≥1）、`pageSize`（默认 100，1–100） |
| 出参 | `PageResult<EduHomeworkRecordRespVO>` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 「查看名单」抽屉的数据源；作业不存在或属他租户返回 `HOMEWORK_NOT_EXISTS`。作业为草稿时返回空分页（草稿无记录行）。学员姓名用 `studentId` 集合一次批量查 `edu_student`（`deleted = 0`），禁止逐行查询；已退班学员仍返回（快照语义，`D-50`）。`inClass` 分两类判定，均一次批量查得、不 JOIN 主查询：① 学员是作业的 `target_type = 2` 指定学员 → 恒为 `true`（指定学员不依赖班级）；② 其余学员 → 用作业全部班级目标的 `target_id` 集合加当页 `studentId` 集合查 `edu_class_student`，存在 `status = 1 在读` 且 `deleted = 0` 的行即 `true`，否则 `false`。排序 `status ASC, student_id ASC` |

`EduHomeworkRecordRespVO` 字段：

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | `Long` | 记录编号 |
| `homeworkId` | `Long` | 作业编号 |
| `studentId` | `Long` | 学员编号 |
| `studentName` | `String` | 学员姓名，`edu_student.name` |
| `status` | `Integer` | 0 未交 / 1 已交 / 2 已批改 |
| `submitTime` | `LocalDateTime` | 标记已交时间，未交为 `null` |
| `score` | `BigDecimal` | 批改得分，未批改为 `null` |
| `remark` | `String` | 批改评语 |
| `inClass` | `Boolean` | 指定学员恒 `true`；班级目标展开的学员看其是否仍在任一班级目标中在读（`edu_class_student.status = 1`）；`false` 时抽屉在姓名后显示「已退班」灰字（`RISK-20`） |

### 2.8 `API-154` 作业记录批量保存

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/record-save` |
| 方法 | `PUT` |
| 权限点 | `edu:homework:record`（`PERM-081`） |
| 入参 | `EduHomeworkRecordSaveReqVO`：`homeworkId`（`Long`，必填）、`items`（`List<EduHomeworkRecordItemVO>`，必填，1–100 项，元素 `studentId`（必填）、`status`（必填，0/1/2）、`score`（可空，0.0–100.0，一位小数）、`remark`（可空，≤255）） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_RECORD_NOT_EXISTS` `1_003_015_002`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 说明 | 一次提交多名学员，单事务；`items` 内 `studentId` 重复返回 `EDU_PARAM_ERROR`（去重后再提交）。逐条按 `(tenant_id, homework_id, student_id)` 条件更新，改前校验记录行存在，不存在返回 `HOMEWORK_RECORD_NOT_EXISTS`。**只更新、不插入、不删除**：名单由发布时生成，补交不新增行。作业已逻辑删除返回 `HOMEWORK_NOT_EXISTS`；**作业已截止仍允许补登记**（不拦）。`status = 2` 时 `score` 必填、`remark` 可空；`status ∈ {0, 1}` 时忽略并清空 `score` / `remark` |

`EduHomeworkRecordItemVO` 校验：

| 字段 | 校验 |
|---|---|
| `studentId` | 必填，且必须属于该作业的记录行，否则 `HOMEWORK_RECORD_NOT_EXISTS` |
| `status` | 必填，取值 0 未交 / 1 已交 / 2 已批改，其它值 `EDU_PARAM_ERROR` |
| `score` | `status = 2` 时必填，0.0–100.0，最多一位小数；`status ≠ 2` 时忽略 |
| `remark` | 可空，≤255 字符；`status ≠ 2` 时忽略 |

记录状态与 `submit_time` 的写入口径：`0 → 1` 或 `0 → 2` 时写 `submit_time = 当前时间`；`1 → 2` 保留原 `submit_time`；`2 → 1` 清空 `score` / `remark`、保留 `submit_time`；`1 → 0` 或 `2 → 0` 清空 `submit_time` / `score` / `remark`。

### 2.9 读时截止兜底

列表与详情返回前统一调用 `resolveStatus(dueTime, status)`：`status = 1 且 dueTime < 当前时间` 时返回 `2`；落库值不变（`D-45`）。该函数只影响响应，不影响 `API-150` / `API-151` / `API-152` 的判定——写接口一律以库中 `status` 为准；同样不影响 `API-153` / `API-154`：登记与批改只看作业是否被逻辑删除，与作业是否截止无关（`D-49`）。

筛选与呈现口径一致：`API-147` 的 `status` 筛选也按兜底状态命中，SQL 条件按取值分三种写出（`#{status}` 为空时不追加该条件）：

| `status` 入参 | SQL 条件 |
|---|---|
| `0` | `status = 0` |
| `1` | `status = 1 AND due_time >= NOW()` |
| `2` | `status = 2 OR (status = 1 AND due_time < NOW())` |

这样「筛已截止」能查到尚未被任务落库、但已过期的记录；响应不需要额外返回 `dbStatus`。

### 2.10 截止任务

`eduHomeworkAutoCloseJob`：`UPDATE edu_homework SET status = 2 WHERE status = 1 AND due_time < NOW() AND deleted = 0`，按租户循环执行（`TenantUtils.execute(tenantId, ...)`，租户列表取 `system_tenant` 中 `status = 0` 的记录）。任务只承担数据一致性，展示正确性不依赖它。

### 2.11 与既有接口的关系

| 既有接口 | 关系 |
|---|---|
| `API-052` 班级分页 / `API-051` 班级详情 | 布置对象（班级）下拉的数据源：`API-052` 提供分页（`pageSize = 100`、最多选 20 个），`API-051` 提供班级名称与状态口径；`API-047` 是课程价目列表（03 模块），与本处无关；本模块不改这些接口 |
| `API-026` 学员简表 | 布置对象（指定学员）下拉的数据源（`id` + `name`）；本模块只消费，不改该接口 |
| `API-064` 课次分页 | 列表「课次」筛选与布置弹窗「关联课次」下拉的数据来源（`classId` 必填、`pageSize = 100`）；本模块只消费，不改该接口的路径、方法、权限点与既有字段 |
| `/admin-api/infra/file/upload` | 附件上传；本模块不改上传接口，只存返回的 `url` |
| `system_users` | 布置人姓名取 `AdminUserApi#getUserMap`，不 JOIN `system_users` |
| `edu_student` | 记录名单与「指定学员」目标的学员姓名，一次 `IN` 批量取 `edu_student.name`，不改该表 |
| `edu_class_student` | 发布时只读取班级目标下 `status = 1 在读` 的学员生成记录行，不写入（`D-50`）；`API-153` 的 `inClass` 只读该表 |

## 3. 状态机

### 3.1 作业 `edu_homework.status`

```mermaid
stateDiagram-v2
    [*] --> 草稿0: 新建
    草稿0 --> 已发布1: API-151 status=1（写 publish_time）
    已发布1 --> 草稿0: API-151 status=0（清空 publish_time）
    已发布1 --> 已截止2: 到期任务 / 读时兜底展示
    已截止2 --> [*]
    草稿0 --> [*]: API-152 逻辑删除
```

| 当前 | 动作 | 目标 | 约束 |
|---|---|---|---|
| — | 新建 | 0 草稿 | `dueTime > 当前时间` |
| 0 | 发布（`API-151` `status=1`） | 1 已发布 | `dueTime > 当前时间` |
| 0 | 修改（`API-150`） | 0 | 允许 |
| 0 | 删除（`API-152`） | 逻辑删除 | 允许 |
| 1 | 撤回（`API-151` `status=0`） | 0 草稿 | 清空 `publish_time` |
| 1 | 到期 | 2 已截止 | `due_time < 当前时间`，任务落库 |
| 2 | 任何写操作 | 拒绝 | `HOMEWORK_STATUS_INVALID` |

已截止为终态：本期不提供「重新发布」与「延长截止」；需要重发就新建一份作业。

### 3.2 作业记录 `edu_homework_record.status`

```mermaid
stateDiagram-v2
    [*] --> 未交0: 发布时按布置对象展开生成
    未交0 --> 已交1: API-154 status=1（写 submit_time）
    未交0 --> 已批改2: API-154 status=2（写 submit_time + score）
    已交1 --> 已批改2: API-154 status=2（写 score，保留 submit_time）
    已交1 --> 未交0: API-154 status=0（清空 submit_time）
    已批改2 --> 已交1: API-154 status=1（清空 score / remark）
    已批改2 --> 未交0: API-154 status=0（清空 submit_time / score / remark）
```

| 当前 | 动作 | 目标 | 约束 |
|---|---|---|---|
| — | 作业发布（`API-151` `status=1`） | 0 未交 | 按 `targets` 展开的学员集合批量插入（班级目标取在读、学员目标取本人），幂等补齐（`D-50`） |
| 0 未交 | 标记已交 | 1 已交 | 写 `submit_time` |
| 0 未交 | 直接批改 | 2 已批改 | `score` 必填 |
| 1 已交 | 批改 | 2 已批改 | `score` 必填，保留 `submit_time` |
| 1 已交 | 退回未交 | 0 未交 | 清空 `submit_time` |
| 2 已批改 | 取消批改 | 1 已交 | 清空 `score` / `remark` |
| 2 已批改 | 退回未交 | 0 未交 | 清空 `submit_time` / `score` / `remark` |
| 任意 | 作业被逻辑删除 | 拒绝 | `HOMEWORK_NOT_EXISTS`；记录行不随之删除 |

已截止（`status = 2`）的作业仍可登记与批改——截止约束的是「学员提交」这个动作，老师事后补登记属常规操作（`D-49`）。

## 4. 与其他模块的约束

- 不扣课时：与 `edu_lesson_consume`、`edu_lesson_student` 零关联。
- 不改 `edu_class` / `edu_class_student` / `edu_lesson`：只读引用，不写入、不监听入班退班事件。
- 统计口径只有一套：`应交` = `edu_homework_record` 行数（发布时按 `targets` 展开的学员快照，`D-50`），`已交` = `status IN (1,2)` 行数，`已批改` = `status = 2` 行数。**不取** `edu_class_student` 的实时在读人数作分母，避免「分子来自作业模块、分母来自班级模块」的两套事实。
- 不写 `edu_class_student`：发布时只读该表取班级目标的在读学员，不写入、不监听入班退班事件。
- 布置对象唯一真相 = `edu_homework_target`：`edu_homework` 不再有 `class_id`；按班级取作业（班级详情页签、列表筛选）一律走目标表 `EXISTS`，不引入第二真相（`D-52`）。
- 附件：只存 URL，文件生命周期由 `infra_file` 管理；作业逻辑删除不删文件。

## 5. 非功能

| 项 | 数字 |
|---|---|
| `API-147` 分页 | P95 ≤ 500ms、P99 ≤ 800ms（每页 20 行，布置对象、班级名、学员名、布置人各一次批量查询） |
| `API-148` 详情 | P95 ≤ 200ms、P99 ≤ 400ms |
| 写接口（`API-149`–`API-152`） | P95 ≤ 300ms、P99 ≤ 600ms |
| `API-151` 发布展开 | 单次 ≤10,000 行插入（20 个目标 × 单目标 500 人上限），P95 ≤ 2s、P99 ≤ 4s |
| `API-153` 记录分页 | P95 ≤ 300ms、P99 ≤ 600ms（单作业 ≤10,000 行，每页 100 行） |
| `API-154` 记录批量保存 | 单次 ≤100 项，P95 ≤ 400ms、P99 ≤ 800ms |
| 记录表数据量 | 首发 ≤1,200,000 行（30,000 份 × 平均 40 人 = 2 个目标 × 20 名在读）；三年目标 ≤8,000,000 行（200,000 份 × 40） |
| 目标表数据量 | 首发 ≤60,000 行（30,000 份 × 平均 2 个目标）；三年目标 ≤400,000 行（200,000 份 × 2） |
| 单机构数据量 | 首发 30,000 条（单租户，压测前提）；三年目标 200,000 条（容量上限）；单班 ≤ 500 条（一学期） |
| 并发 | 沿用 `docs/modules/cross/05-nfr.md` `NFR-07`：混合读场景 50 VU × 10 分钟，错误率 < 0.1%，无 > 0.5s 慢 SQL；本期不另立并发数字 |
| 截止任务 | 首发 ≤ 30,000 行扫描，P95 ≤ 5s；`idx_tenant_status_due` 覆盖 |

## 6. 禁止改动区

- `yudao-framework` 全部子模块：不改租户拦截器、不改 `AdminUserApi`、不改文件上传。
- `yudao-module-system` / `yudao-module-infra`：不改任何 Controller、Service、DO。
- 既有 edu 接口：`API-026`、`API-051`、`API-052`、`API-064`、`API-065`、`API-079` 等一律只读引用，签名与行为不变。
- 既有表：`edu_class`、`edu_class_student`、`edu_lesson`、`edu_lesson_student` 一列不改、一个索引不改。
- 上游种子 `sql/mysql/ruoyi-vue-pro.sql`：不改；教育菜单只走 `cross/sql/V1__edu_menu_seed.sql`。

## 7. 建表脚本

见同目录 `sql/ddl.sql`。脚本用 `CREATE TABLE IF NOT EXISTS`，可重复执行：表已存在时不做任何改动，也不执行 `DROP`。
