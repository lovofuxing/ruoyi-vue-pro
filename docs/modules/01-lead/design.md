# 01 销售线索 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-01 `edu_follow_up`

- 说明：跟进记录
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`FollowUpDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `type` | `varchar(20)` | NO | `NULL` | 跟进方式（字典 edu_follow_type） |
| `stage` | `varchar(20)` | YES | `NULL` | 跟进阶段（字典 edu_follow_stage） |
| `content` | `varchar(1000)` | YES | `NULL` | 沟通内容 |
| `planned_time` | `datetime` | YES | `NULL` | 计划下次跟进时间 |
| `finish_time` | `datetime` | YES | `NULL` | 完成时间 |
| `status` | `tinyint` | NO | `0` | 状态：0待跟进 1已完成 2已取消 |
| `track_user_id` | `bigint` | YES | `NULL` | 跟进人 |
| `course_id` | `bigint` | YES | `NULL` | 关联课程 |
| `next_remark` | `varchar(500)` | YES | `NULL` | 下次跟进备注 |
| `images` | `varchar(2000)` | YES | `NULL` | 图片 JSON 数组 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_student_time` | `tenant_id`, `student_id`, `create_time` |
| 普通 | `idx_tenant_status_plan` | `tenant_id`, `status`, `planned_time` |

### TBL-02 `edu_trial`

- 说明：试听记录
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`TrialDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | 试听课程 |
| `class_id` | `bigint` | YES | `NULL` | 试听班级 |
| `lesson_id` | `bigint` | YES | `NULL` | 关联课次 |
| `trial_date` | `date` | NO | `NULL` | 试听日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `teacher_id` | `bigint` | YES | `NULL` | 试听老师 |
| `status` | `tinyint` | NO | `0` | 状态：0已预约 1已体验 2已过期 3已取消 |
| `converted` | `bit(1)` | NO | `b'0'` | 是否转化报名 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |
| 普通 | `idx_tenant_date` | `tenant_id`, `trial_date` |
| 普通 | `idx_tenant_status` | `tenant_id`, `status` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-001 | PUT | `/admin-api/edu/student/assign` | `edu:student:assign` | EduStudentAssignReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 分配跟进人 |
| API-002 | PUT | `/admin-api/edu/student/transfer-pool` | `edu:student:assign` | EduStudentTransferPoolReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 移入公有池 |
| API-003 | PUT | `/admin-api/edu/student/claim` | `edu:student:claim` | EduStudentClaimReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 领取 |
| API-004 | GET | `/admin-api/edu/student/pool-page` | `edu:student:pool:query` | EduStudentPageReqVO | PageResult<EduStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 公有池分页 |
| API-005 | POST | `/admin-api/edu/follow-up/create` | `edu:follow-up:create` | EduFollowUpSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | 跟进新增 |
| API-006 | PUT | `/admin-api/edu/follow-up/update` | `edu:follow-up:update` | EduFollowUpSaveReqVO | Boolean | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000 | 跟进修改 |
| API-007 | DELETE | `/admin-api/edu/follow-up/delete?id=` | `edu:follow-up:delete` | id: Long | Boolean | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000 | 跟进删除 |
| API-008 | GET | `/admin-api/edu/follow-up/get?id=` | `edu:follow-up:query` | id: Long | EduFollowUpRespVO | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000 | 跟进查询详情 |
| API-009 | GET | `/admin-api/edu/follow-up/page` | `edu:follow-up:query` | EduFollowUpPageReqVO | PageResult<EduFollowUpRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 跟进分页查询 |
| API-010 | GET | `/admin-api/edu/follow-up/timeline?studentId=` | `edu:follow-up:query` | studentId: Long | List<EduFollowUpRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 跟进时间线 |
| API-011 | PUT | `/admin-api/edu/follow-up/finish?id=` | `edu:follow-up:update` | id: Long | Boolean | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000；`EDU_PARAM_ERROR` 1_003_000_000 | 跟进完成 |
| API-012 | GET | `/admin-api/edu/follow-up/todo-page` | `edu:follow-up:query` | EduFollowUpPageReqVO | PageResult<EduFollowUpRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 跟进待办分页 |
| API-013 | POST | `/admin-api/edu/trial/create` | `edu:trial:create` | EduTrialSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | 试听新增 |
| API-014 | PUT | `/admin-api/edu/trial/update` | `edu:trial:update` | EduTrialSaveReqVO | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000 | 试听修改 |
| API-015 | DELETE | `/admin-api/edu/trial/delete?id=` | `edu:trial:delete` | id: Long | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000 | 试听删除 |
| API-016 | GET | `/admin-api/edu/trial/page` | `edu:trial:query` | EduTrialPageReqVO | PageResult<EduTrialRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 试听分页查询 |
| API-017 | PUT | `/admin-api/edu/trial/finish?id=` | `edu:trial:update` | id: Long | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000；`EDU_PARAM_ERROR` 1_003_000_000 | 试听完成 |
| API-018 | PUT | `/admin-api/edu/trial/cancel?id=` | `edu:trial:update` | id: Long | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000；`EDU_PARAM_ERROR` 1_003_000_000 | 试听取消 |
| API-019 | POST | `/admin-api/edu/trial/convert` | `edu:trial:update` | EduTrialConvertReqVO | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000；`EDU_PARAM_ERROR` 1_003_000_000 | 试听转报名 |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 试听单 `edu_trial.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 已预约 | 1 / 2 / 3 | 登记结果 / 过期任务 / 取消 |
| 1 | 已体验 | — | 终态（转报名不改试听状态） |
| 2 | 已过期 | — | 终态 |
| 3 | 已取消 | — | 终态 |

### 3.2 线索（`edu_student.status`，本模块只用 `1`）

线索本身无独立状态机；状态迁移在 02 学员模块定义，本模块所有写操作要求 `status = 1`，否则返回 `STUDENT_STATUS_INVALID`。

## 4. 与其他模块的约束

- 线索与学员同表（D-01）；学员编号已定（D-19 / OP-01 关闭）：不设业务编号，对外显示姓名 + 手机号后 4 位。
- 本模块不建自己的学员表，只读写 `edu_student` / `edu_student_guardian`（属于 02 模块）。
