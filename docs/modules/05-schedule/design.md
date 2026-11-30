# 05 排课与课次 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-09 `edu_lesson`

- 说明：课次
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`LessonDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `teacher_id` | `bigint` | YES | `NULL` | 授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `lesson_date` | `date` | NO | `NULL` | 上课日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `seq_no` | `int` | YES | `NULL` | 第几次课 |
| `status` | `tinyint` | NO | `0` | 状态：0待上课 1已上课 2已取消 3已调课 |
| `source` | `tinyint` | NO | `1` | 来源：1手工 2批量 3调课 |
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
| 普通 | `idx_tenant_class_date` | `tenant_id`, `class_id`, `lesson_date` |
| 普通 | `idx_tenant_teacher_date` | `tenant_id`, `teacher_id`, `lesson_date` |
| 普通 | `idx_tenant_date_status` | `tenant_id`, `lesson_date`, `status` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-058 | POST | `/admin-api/edu/lesson/create` | `edu:lesson:create` | EduLessonSaveReqVO | EduLessonSaveRespVO | `EDU_PARAM_ERROR` 1_003_000_000 | 课次新增 |
| API-059 | PUT | `/admin-api/edu/lesson/update` | `edu:lesson:update` | EduLessonSaveReqVO | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000 | 课次修改 |
| API-060 | DELETE | `/admin-api/edu/lesson/delete?id=` | `edu:lesson:delete` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000 | 课次删除 |
| API-061 | GET | `/admin-api/edu/lesson/get?id=` | `edu:lesson:query` | id: Long | EduLessonRespVO | `LESSON_NOT_EXISTS` 1_003_006_000 | 课次查询详情 |
| API-062 | GET | `/admin-api/edu/lesson/page` | `edu:lesson:query` | EduLessonPageReqVO | PageResult<EduLessonRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 课次分页查询 |
| API-063 | GET | `/admin-api/edu/lesson/calendar` | `edu:lesson:query` | EduLessonCalendarReqVO | List<EduLessonCalendarRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 课次日历查询 |
| API-064 | POST | `/admin-api/edu/lesson/batch-create` | `edu:lesson:create` | EduLessonBatchCreateReqVO | EduLessonBatchCreateRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课次batch-create |
| API-065 | PUT | `/admin-api/edu/lesson/cancel?id=` | `edu:lesson:update` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课次取消 |
| API-066 | PUT | `/admin-api/edu/lesson/reschedule` | `edu:lesson:update` | EduLessonRescheduleReqVO | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课次调课 |
| API-067 | POST | `/admin-api/edu/lesson/check-conflict` | `edu:lesson:query` | EduLessonConflictReqVO | EduLessonConflictRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课次check-conflict |
| API-068 | GET | `/admin-api/edu/lesson/conflict-today` | `edu:lesson:query` | EduLessonConflictTodayReqVO | List<EduLessonConflictTodayRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 今日冲突课次（`FR-02`） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 课次 `edu_lesson.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 待上课 | 1 / 2 / 3 | 点名完成 / 取消 / 停课 |
| 1 | 已上课 | — | 终态（撤销点名回到 0） |
| 2 | 已取消 | — | 终态 |
| 3 | 已停课 | 0 | 复课 |

## 4. 与其他模块的约束

- 冲突模式默认值由 `teacher_hard` 改为 `all_warn`（D-09，Jonny 2026-11-29 裁决）。
