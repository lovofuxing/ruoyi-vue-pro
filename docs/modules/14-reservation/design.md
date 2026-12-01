# 14 班级约课 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-27 `edu_reservation`

- 说明：约课记录
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ReservationDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `biz_type` | `tinyint` | NO | `1` | 约课类型：1 班级约课 2 私教约课（D-34） |
| `target_id` | `bigint` | NO | `0` | 约课目标：biz_type=1 指向课次 edu_lesson.id，biz_type=2 指向可约时段 edu_teacher_available.id（D-35） |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `0` | 课程编号：班级约课取该班课程，私教约课取学员所购课程 |
| `teacher_id` | `bigint` | NO | `0` | 老师编号：私教约课必填，班级约课取课次老师 |
| `reserve_date` | `date` | NO | `NULL` | 约课日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `channel` | `tinyint` | NO | `1` | 来源渠道：1机构代约 2家长自助 3小程序 4开放接口（首发只产生 1，D-33） |
| `status` | `tinyint` | NO | `0` | 状态：0待确认 1已确认 2已取消 3已上课 4爽约 5待审核（仅 reservation.auto-join-lesson=false） |
| `lesson_id` | `bigint` | NO | `0` | 成课后生成的课次：私教约课达最低人数时生成；班级约课等于 target_id |
| `approve_time` | `datetime` | YES | `NULL` | 审核通过时间；未开启审核为空 |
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
| 唯一 | `uk_tenant_biz_target_student` | `tenant_id`, `biz_type`, `target_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id`, `reserve_date` |
| 普通 | `idx_tenant_biz_date` | `tenant_id`, `biz_type`, `reserve_date`, `status` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-137 | POST | `/admin-api/edu/reservation/create` | `edu:reservation:update` | EduReservationCreateReqVO（含 `bizType`：1 班级约课 / 2 私教约课，`targetId` 指向课次或可约时段） | Long（新建主键） | `RESERVATION_NOT_OPEN` 1_003_014_006；`RESERVATION_FULL` 1_003_014_002；`RESERVATION_DUPLICATE` 1_003_014_003；`TEACHER_AVAILABLE_NOT_EXISTS` 1_003_014_005；`EDU_PARAM_ERROR` 1_003_000_000 | 机构代学员约课（两类共用，`biz_type` 分流校验） |
| API-138 | PUT | `/admin-api/edu/reservation/approve?id=` | `edu:reservation:approve` | id: Long | Boolean | `RESERVATION_NOT_EXISTS` 1_003_014_004；`RESERVATION_STATUS_INVALID` 1_003_014_001 | 审核约课（`reservation.auto-join-lesson=false` 时把 `5 待审核` 置 `1 已确认` 并写课次学员行） |
| API-139 | PUT | `/admin-api/edu/reservation/cancel?id=` | `edu:reservation:update` | id: Long | Boolean | `RESERVATION_NOT_EXISTS` 1_003_014_004；`RESERVATION_STATUS_INVALID` 1_003_014_001 | 取消约课（开课前 `reservation.cancel-before-hours` 小时外） |
| API-140 | GET | `/admin-api/edu/reservation/page` | `edu:reservation:query` | EduReservationPageReqVO（含 `bizType`、`lessonId`） | PageResult<EduReservationRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 约课记录分页（两类共用） |
| API-141 | GET | `/admin-api/edu/reservation/get?id=` | `edu:reservation:query` | id: Long | EduReservationRespVO | `RESERVATION_NOT_EXISTS` 1_003_014_004 | 约课记录详情 |
| API-142 | GET | `/admin-api/edu/reservation/candidates?studentId=&targetId=&bizType=` | `edu:reservation:query` | studentId: Long；targetId: Long；bizType: Integer | List<EduReservationCandidateRespVO> | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 可约课程与可约性（班级取该班关联课程 ∩ 学员有效账户；私教取学员所购课程） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

`edu_reservation.status`（`biz_type` 1 班级 / 2 私教共用）

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 待确认 | 1、2 | 确认 / 取消 |
| 5 | 待审核 | 1、2 | 审核通过 / 取消（仅 `auto-join-lesson=false`） |
| 1 | 已确认 | 2、3、4 | 取消 / 上课 / 爽约 |
| 2 | 已取消 | — | 终态，名额释放 |
| 3 | 已上课 | — | 终态，扣课由点名完成 |
| 4 | 爽约 | — | 终态，扣课按 `attendance.absent.deduct` 与 `reservation.no-show-deduct` 的交集 |

两类差异（不改状态迁移）：`biz_type=1` 校验课次开放、容量与班级关联课程；`biz_type=2` 校验老师时段上座上限与学员已购课程，并在达最低人数时成课（`12-tutoring`）。

## 4. 与其他模块的约束

- `M17`：`OP-08` 裁决约课纳入首发；`D-34` 后本模块只做班级约课，私教约课在 `12-tutoring`。
- `OP-10` 已关闭（D-33）：首发只做机构侧代约，家长端后期接入；预留 `channel`、`operator_type` 与 `/edu/app-api/reservation/*` 契约占位。
- `OP-11` 已关闭（D-35）：删除 `edu_reservation_plan`，约课挂已存在课次，`edu_lesson` 加 `open_reserve` / `reserve_capacity` / `max_per_student`。
- 配置项 11 项（`D-36`）：租户级 8 项 `reservation.*`、私教级 3 项 `tutoring.*`、课次级 3 列在 `edu_lesson`。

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
