# 12 私教约课 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-29 `edu_teacher_available`

- 说明：老师可约时间
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`TeacherAvailableDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `teacher_id` | `bigint` | NO | `NULL` | 老师编号 |
| `week_day` | `tinyint` | NO | `1` | 星期：1-7 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `max_students` | `tinyint` | NO | `1` | 该时段上座上限：1-3（1v1/1v2/1v3，D-34） |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_teacher_slot` | `tenant_id`, `teacher_id`, `week_day`, `start_time` |
| 普通 | `idx_tenant_teacher` | `tenant_id`, `teacher_id` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-128 | GET | `/admin-api/edu/teacher-available/list?teacherId=` | `edu:tutoring:query` | teacherId: Long | List<EduTeacherAvailableRespVO> | `TEACHER_NOT_EXISTS` 1_003_013_000 | 私教可约时间列表 |
| API-129 | POST | `/admin-api/edu/teacher-available/save` | `edu:tutoring:update` | EduTeacherAvailableSaveReqVO | Boolean | `TEACHER_NOT_EXISTS` 1_003_013_000；`EDU_PARAM_ERROR` 1_003_000_000 | 保存私教可约时间（全量覆盖，上座上限 1-3） |
| API-130 | GET | `/admin-api/edu/teacher-available/slots?teacherId=&date=` | `edu:tutoring:query` | teacherId: Long；date: LocalDate | List<EduTeacherSlotRespVO> | `TEACHER_NOT_EXISTS` 1_003_013_000 | 某日可约时段与剩余名额（私教约课） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 可约时段 `edu_teacher_available.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 启用 | 1 | 停用 |
| 1 | 停用 | 0 | 启用 |

### 3.2 私教预约记录 `edu_reservation.status`（biz_type=2）

状态机与班级约课完全共用，见 `14-reservation/design.md` 第 3 节；差异仅在校验：私教看时段上座上限（`max_students` 1-3），班级看班级容量（`capacity`），两者都不改状态迁移。

## 4. 与其他模块的约束

- `OP-03`（私教形态）已关闭：不进班级、1v2/1v3、按老师级别定价、按次扣课（D-22 / D-27）。
- `D-34`：班级约课与私教约课是两个模块，预约单共用一张表、用 `biz_type` 分流。
- `OP-11`：名额设置 `edu_reservation_plan` 与排课计划 `edu_schedule_plan` 是否合并待 Jonny 拍板，文档按「保留两张」写。
