# 06 点名与考勤 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-10 `edu_attendance`

- 说明：点名记录
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`AttendanceDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `lesson_id` | `bigint` | NO | `NULL` | 课次编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号（冗余） |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `status` | `tinyint` | NO | `0` | 状态：0未点名 1出勤 2缺勤 3请假 4补课 |
| `check_time` | `datetime` | YES | `NULL` | 点名时间 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `source` | `tinyint` | NO | `1` | 来源：1老师 2前台 3导入 |
| `consume_status` | `tinyint` | NO | `0` | 课消状态：0未扣 1已扣 2已撤销 |
| `remark` | `varchar(200)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_lesson_student` | `tenant_id`, `lesson_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |
| 普通 | `idx_tenant_class` | `tenant_id`, `class_id` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-069 | GET | `/admin-api/edu/attendance/list-by-lesson?lessonId=` | `edu:attendance:query` | lessonId: Long | List<EduAttendanceRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 点名按课次列表 |
| API-070 | POST | `/admin-api/edu/attendance/check` | `edu:attendance:check` | EduAttendanceCheckReqVO | EduAttendanceCheckRespVO | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 单个点名 |
| API-071 | POST | `/admin-api/edu/attendance/batch-check` | `edu:attendance:check` | EduAttendanceBatchCheckReqVO | EduAttendanceBatchCheckRespVO | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 批量点名 |
| API-072 | PUT | `/admin-api/edu/attendance/update-status` | `edu:attendance:update` | EduAttendanceUpdateStatusReqVO | Boolean | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 改状态（含冲正） |
| API-073 | PUT | `/admin-api/edu/attendance/revoke` | `edu:attendance:revoke` | EduAttendanceRevokeReqVO | Boolean | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 撤销 |
| API-074 | GET | `/admin-api/edu/attendance/page` | `edu:attendance:query` | EduAttendancePageReqVO | PageResult<EduAttendanceRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 点名记录 |
| API-075 | GET | `/admin-api/edu/attendance/student-page?studentId=` | `edu:attendance:query` | EduAttendancePageReqVO | PageResult<EduAttendanceRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 学员上课记录 |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 点名 `edu_attendance.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 未点名 | 1 / 2 / 3 / 4 | 点名 |
| 1 | 出勤 | 0（撤销） | 撤销 |
| 2 | 缺勤 | 0（撤销） | 撤销 |
| 3 | 请假 | 0（撤销） | 撤销 |
| 4 | 补课 | 0（撤销） | 撤销 |

撤销窗口由平台配置 `yudao.edu.attendance-revoke-days`（默认 60）控制。

## 4. 与其他模块的约束

- 扣课规则 D-05：出勤扣、缺勤扣、请假不扣、补课不扣；对应租户开关 `attendance.absent.deduct=true`、`attendance.leave.deduct=false`、`attendance.makeup.deduct=false`。
