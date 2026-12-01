# 14 约课 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-27 `edu_reservation_plan`

- 说明：约课计划
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ReservationPlanDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | 计划名称 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `teacher_id` | `bigint` | NO | `0` | 老师编号，0 = 不限 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `week_day` | `tinyint` | NO | `1` | 星期：1-7 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `start_date` | `date` | NO | `NULL` | 生效开始日期 |
| `end_date` | `date` | NO | `NULL` | 生效结束日期 |
| `capacity` | `int` | NO | `1` | 可约人数 |
| `max_per_student` | `int` | NO | `1` | 每名学员可约次数上限 |
| `status` | `tinyint` | NO | `0` | 状态：0草稿 1已发布 2已关闭 |
| `publish_time` | `datetime` | YES | `NULL` | 发布时间 |
| `close_time` | `datetime` | YES | `NULL` | 关闭时间 |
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
| 普通 | `idx_tenant_teacher_time` | `tenant_id`, `teacher_id`, `week_day`, `start_time` |
| 普通 | `idx_tenant_course` | `tenant_id`, `course_id`, `status` |

### TBL-28 `edu_reservation`

- 说明：约课记录
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ReservationDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `plan_id` | `bigint` | NO | `NULL` | 约课计划编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `teacher_id` | `bigint` | NO | `0` | 老师编号（冗余） |
| `reserve_date` | `date` | NO | `NULL` | 约课日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `channel` | `tinyint` | NO | `1` | 来源渠道：1机构代约 2家长自助 3小程序 4开放接口（首发只产生 1，D-33） |
| `status` | `tinyint` | NO | `0` | 状态：0待确认 1已确认 2已取消 3已上课 4爽约 |
| `lesson_id` | `bigint` | NO | `0` | 关联课次，0 = 未生成 |
| `cancel_time` | `datetime` | YES | `NULL` | 取消时间 |
| `operator_id` | `bigint` | NO | `0` | 操作人编号（员工/家长/学员，随 operator_type） |
| `operator_type` | `tinyint` | NO | `1` | 操作者身份：1员工 2家长 3学员本人（首发只产生 1，D-33） |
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
| 唯一 | `uk_tenant_plan_student_date` | `tenant_id`, `plan_id`, `student_id`, `reserve_date` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id`, `reserve_date` |
| 普通 | `idx_tenant_plan_date` | `tenant_id`, `plan_id`, `reserve_date`, `status` |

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
| API-134 | POST | `/admin-api/edu/reservation-plan/create` | `edu:reservation:update` | EduReservationPlanSaveReqVO | Long（新建主键） | `COURSE_NOT_EXISTS` 1_003_004_000；`TEACHER_NOT_EXISTS` 1_003_013_000；`EDU_PARAM_ERROR` 1_003_000_000 | 新建约课计划 |
| API-135 | PUT | `/admin-api/edu/reservation-plan/update` | `edu:reservation:update` | EduReservationPlanSaveReqVO | Boolean | `RESERVATION_PLAN_NOT_EXISTS` 1_003_014_000；`RESERVATION_PLAN_STATUS_INVALID` 1_003_014_001 | 修改约课计划（仅草稿） |
| API-136 | DELETE | `/admin-api/edu/reservation-plan/delete?id=` | `edu:reservation:update` | id: Long | Boolean | `RESERVATION_PLAN_NOT_EXISTS` 1_003_014_000；`RESERVATION_PLAN_STATUS_INVALID` 1_003_014_001 | 删除约课计划（已有约课时拒绝） |
| API-137 | GET | `/admin-api/edu/reservation-plan/get?id=` | `edu:reservation:query` | id: Long | EduReservationPlanRespVO | `RESERVATION_PLAN_NOT_EXISTS` 1_003_014_000 | 约课计划详情 |
| API-138 | GET | `/admin-api/edu/reservation-plan/page` | `edu:reservation:query` | EduReservationPlanPageReqVO | PageResult<EduReservationPlanRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 约课计划分页 |
| API-139 | PUT | `/admin-api/edu/reservation-plan/publish?id=` | `edu:reservation:publish` | id: Long | Boolean | `RESERVATION_PLAN_NOT_EXISTS` 1_003_014_000；`RESERVATION_PLAN_STATUS_INVALID` 1_003_014_001 | 发布约课计划 |
| API-140 | PUT | `/admin-api/edu/reservation-plan/close?id=` | `edu:reservation:publish` | id: Long | Boolean | `RESERVATION_PLAN_NOT_EXISTS` 1_003_014_000；`RESERVATION_PLAN_STATUS_INVALID` 1_003_014_001 | 关闭约课计划 |
| API-141 | POST | `/admin-api/edu/reservation/create` | `edu:reservation:update` | EduReservationCreateReqVO | Long（新建主键） | `RESERVATION_PLAN_NOT_EXISTS` 1_003_014_000；`RESERVATION_PLAN_STATUS_INVALID` 1_003_014_001；`RESERVATION_FULL` 1_003_014_002；`RESERVATION_DUPLICATE` 1_003_014_003 | 机构代学员约课 |
| API-142 | PUT | `/admin-api/edu/reservation/cancel?id=` | `edu:reservation:update` | id: Long | Boolean | `RESERVATION_NOT_EXISTS` 1_003_014_004；`RESERVATION_PLAN_STATUS_INVALID` 1_003_014_001 | 取消约课（开课前 N 小时） |
| API-143 | GET | `/admin-api/edu/reservation/page` | `edu:reservation:query` | EduReservationPageReqVO | PageResult<EduReservationRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 约课记录分页 |
| API-144 | GET | `/admin-api/edu/reservation/get?id=` | `edu:reservation:query` | id: Long | EduReservationRespVO | `RESERVATION_NOT_EXISTS` 1_003_014_004 | 约课记录详情 |
| API-145 | GET | `/admin-api/edu/reservation/student-courses?studentId=` | `edu:reservation:query` | studentId: Long | List<EduReservationCourseRespVO> | `STUDENT_NOT_EXISTS` 1_003_001_000 | 学员可约课程（来自有效课时账户） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 约课计划 `edu_reservation_plan.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 草稿 | 1 | 发布 |
| 1 | 已发布 | 2 | 关闭 |
| 2 | 已关闭 | — | 终态；重新开放需新建计划 |

### 3.2 约课记录 `edu_reservation.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 待确认 | 1、2 | 确认 / 取消 |
| 1 | 已确认 | 2、3、4 | 取消 / 转课次 / 爽约 |
| 2 | 已取消 | — | 终态，名额释放 |
| 3 | 已上课 | — | 终态，扣课由点名完成 |
| 4 | 爽约 | — | 终态，扣课按 `attendance.absent.deduct` |

## 4. 与其他模块的约束

- M17：OP-08 裁决纳入首发，新增模块与 3 张表；菜单挂教务中心「约课管理」。
- OP-10 已关闭（D-33）：首发只做机构侧代约/代选班，家长端后期接入；预留 `channel`、`operator_type` 与 `/edu/app-api/reservation/*` 契约占位，接入时不改表结构、不改管理端接口契约。

## 5. 家长端接入预留（D-33，本轮不做）

首发只做机构侧：教务、顾问、老师在后台为学员代约、代选班；家长端自助后期接入。本节列出已预留的落点与后期要补的四项，**接入时不改表结构、不改管理端接口契约**。

### 5.1 已预留（首发已落库）

| 预留项 | 落点 | 首发取值 | 后期用法 |
|---|---|---|---|
| 来源渠道 | `edu_reservation.channel` | `1` 机构代约 | `2` 家长自助 / `3` 小程序 / `4` 开放接口 |
| 操作者身份 | `edu_reservation.operator_id` + `operator_type` | `1` 员工 | `2` 家长 / `3` 学员本人 |
| 班级可约开关 | `edu_class.allow_online_select` | 机构侧代选与将来家长端同一判定 | 不改语义、不加字段 |
| 接口分层 | `/edu/reservation/*`（管理端） | 已实现 | `/edu/app-api/reservation/*`（家长端，占位） |

### 5.2 后期要补的四项（本轮不做）

| # | 项 | 说明 | 是否改表 |
|---|---|---|---|
| 1 | `edu_parent_student` 家长-学员关系 | 家长账号与学员的多对多关系，含关系类型与主联系人 | 新增表，不改既有表 |
| 2 | 家长登录态 | 家长端登录、令牌与租户绑定 | 不改表 |
| 3 | 消息通知 | 约课成功 / 取消 / 改期通知，本轮只写站内消息与操作日志 | 新增通知模板配置，不改表 |
| 4 | 在线支付 | 家长端自助购课支付，复用支付模块（当前未启用） | 不改表 |

### 5.3 家长端契约占位（未实现）

| 方法 | 路径 | 说明 |
|---|---|---|
| `POST` | `/edu/app-api/reservation/create` | 家长为本人子女约课（未实现 · 家长端版本提供） |
| `POST` | `/edu/app-api/reservation/cancel` | 家长取消约课（未实现 · 家长端版本提供） |
| `GET` | `/edu/app-api/reservation/page` | 家长查看本人子女约课记录（未实现 · 家长端版本提供） |

占位接口**不建菜单、不建角色、不建权限点，也不计入 `API-` 编号**；家长端接入时再按 `API-` 规范编号，管理端 `/edu/reservation/*` 契约不变。

### 5.4 本轮不做清单（7 项）

分享链接、二维码、免登录令牌、H5 报名页、家长端登录、在线支付、家长自助改期。
