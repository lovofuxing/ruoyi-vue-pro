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
| `class_id` | `bigint` | YES | `NULL` | 班级编号；为空 = 私教课或临时课 |
| `schedule_id` | `bigint` | YES | `NULL` | 排课计划编号；手工排课为空 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `dec_count` | `decimal(4,1)` | NO | `1.0` | 本次应扣课时数 |
| `on_trial` | `bit(1)` | NO | `b'0'` | 是否试听课次 |
| `teacher_id` | `bigint` | YES | `NULL` | 授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `lesson_date` | `date` | NO | `NULL` | 上课日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `seq_no` | `int` | YES | `NULL` | 第几次课 |
| `status` | `tinyint` | NO | `0` | 状态：0待上课 1已上课 2已取消 3已停课 |
| `source` | `tinyint` | NO | `1` | 来源：1手工 2批量 3调课 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |
| `open_reserve` | `bit(1)` | NO | `b'0'` | 是否开放约课：1 开放（D-35） |
| `reserve_capacity` | `int` | NO | `0` | 本课次可约人数上限；0 = 取班级容量 |
| `max_per_student` | `int` | NO | `1` | 每名学员本课次可约次数上限 |
| `min_students` | `int` | NO | `0` | 最低开课人数：0 = 取班级 min_open_students，1-500 覆盖（D-36） |
| `conflict_flag` | `bit(1)` | NO | `b'0'` | 是否带冲突保存：1 是（D-32） |
| `conflict_detail` | `varchar(1000)` | YES | `NULL` | 冲突明细快照（老师/教室/学员） |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_class_date` | `tenant_id`, `class_id`, `lesson_date` |
| 普通 | `idx_tenant_teacher_date` | `tenant_id`, `teacher_id`, `lesson_date` |
| 普通 | `idx_tenant_date_status` | `tenant_id`, `lesson_date`, `status` |

### TBL-10 `edu_schedule_plan`

- 说明：排课计划
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`SchedulePlanDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `0` | 班级编号，0 = 私教/无班计划 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `name` | `varchar(100)` | NO | `NULL` | 计划名称 |
| `start_date` | `date` | NO | `NULL` | 计划开始日期 |
| `end_date` | `date` | NO | `NULL` | 计划结束日期 |
| `dec_lessons` | `decimal(4,1)` | NO | `1.0` | 每次扣课时数（默认值，可逐课次调整） |
| `lesson_count` | `int` | NO | `0` | 预排课次数量 |
| `exclude_holiday` | `bit(1)` | NO | `b'0'` | 是否排除节假日 |
| `conflict_result` | `varchar(1000)` | YES | `NULL` | 生成时冲突检查结果摘要 |
| `status` | `tinyint` | NO | `0` | 状态：0草稿 1已生成 2已停用 |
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
| 普通 | `idx_tenant_class` | `tenant_id`, `class_id`, `status` |
| 普通 | `idx_tenant_course` | `tenant_id`, `course_id` |

### TBL-11 `edu_schedule_rule`

- 说明：排课时段规则
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ScheduleRuleDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `plan_id` | `bigint` | NO | `NULL` | 排课计划编号 |
| `week_day` | `tinyint` | NO | `1` | 星期几：1 周一 … 7 周日 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `teacher_id` | `bigint` | YES | `NULL` | 授课老师 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_plan` | `tenant_id`, `plan_id` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-060 | POST | `/admin-api/edu/lesson/create` | `edu:lesson:create` | EduLessonSaveReqVO（含 `confirmConflict`） | EduLessonSaveRespVO | `EDU_PARAM_ERROR` 1_003_000_000；`CLASS_COURSE_NOT_EXISTS` 1_003_005_006 | 课次新增（`class_id` 非空时课程须在班级课程集合内） |
| API-061 | PUT | `/admin-api/edu/lesson/update` | `edu:lesson:update` | EduLessonSaveReqVO（含 `confirmConflict`） | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`CLASS_COURSE_NOT_EXISTS` 1_003_005_006；`LESSON_HAS_ATTENDANCE` 1_003_006_003；`LESSON_STATUS_INVALID` 1_003_006_004；`LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013 | 课次修改（改动排课字段时按 `§2.2` 校验课次状态） |
| API-062 | DELETE | `/admin-api/edu/lesson/delete?id=` | `edu:lesson:delete` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000；`LESSON_HAS_ATTENDANCE` 1_003_006_003 | 课次删除（`status ∈ {0,2,3}` 可删，`1 已上课` 拒绝，见 `§2.2`） |
| API-063 | GET | `/admin-api/edu/lesson/get?id=` | `edu:lesson:query` | id: Long | EduLessonRespVO | `LESSON_NOT_EXISTS` 1_003_006_000 | 课次查询详情 |
| API-064 | GET | `/admin-api/edu/lesson/page` | `edu:lesson:query` | EduLessonPageReqVO | PageResult<EduLessonRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 课次分页查询 |
| API-065 | GET | `/admin-api/edu/lesson/calendar` | `edu:lesson:query` | EduLessonCalendarReqVO（`dateFrom`、`dateTo` 必填，区间 ≤62 天；`classId`、`teacherId` 可选，均传时取交集） | List<EduLessonCalendarRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 课次日历查询（`classId` 为空 = 全校课表；`classId` 非空 = 班级课表，`D-40`，响应字段见 §2.1） |
| API-066 | POST | `/admin-api/edu/lesson/batch-create` | `edu:lesson:create` | EduLessonBatchCreateReqVO | EduLessonBatchCreateRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000；`CLASS_COURSE_NOT_EXISTS` 1_003_005_006 | 课次批量新增 |
| API-067 | PUT | `/admin-api/edu/lesson/cancel?id=` | `edu:lesson:update` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课次取消 |
| API-068 | PUT | `/admin-api/edu/lesson/reschedule` | `edu:lesson:update` | EduLessonRescheduleReqVO | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000；`LESSON_HAS_ATTENDANCE` 1_003_006_003；`LESSON_STATUS_INVALID` 1_003_006_004；`LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013 | 课次调课（仅 `status = 0 待上课`） |
| API-069 | POST | `/admin-api/edu/lesson/check-conflict` | `edu:lesson:query` | EduLessonConflictReqVO | EduLessonConflictRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课次check-conflict |
| API-070 | GET | `/admin-api/edu/lesson/conflict-today` | `edu:lesson:query` | EduLessonConflictTodayReqVO | List<EduLessonConflictTodayRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 今日冲突课次（`FR-02`） |
| API-071 | GET | `/admin-api/edu/lesson/reserve-page` | `edu:reservation:query` | EduLessonReservePageReqVO（classId、dateFrom、dateTo、openReserve） | PageResult<EduLessonReserveRespVO>（含 `openReserve`、`reserveCapacity`、`maxPerStudent`、`reservedCount`） | `CLASS_NOT_EXISTS` 1_003_005_000 | 可开放约课的课次分页（课次开放设置用，D-35） |
| API-072 | PUT | `/admin-api/edu/lesson/reserve-setting` | `edu:reservation:update` | EduLessonReserveSettingReqVO（`lessonIds` + `openReserve` / `reserveCapacity` / `maxPerStudent` / `minStudents`） | Integer（更新条数） | `LESSON_NOT_EXISTS` 1_003_006_000；`LESSON_STATUS_INVALID` 1_003_006_004；`EDU_PARAM_ERROR` 1_003_000_000 | 批量设置课次开放约课（课次开放设置，D-35） |
| API-073 | POST | `/admin-api/edu/schedule-plan/create` | `edu:schedule:create` | EduSchedulePlanSaveReqVO | Long（新建主键） | `CLASS_NOT_EXISTS` 1_003_005_000；`COURSE_NOT_EXISTS` 1_003_004_000；`CLASS_COURSE_NOT_EXISTS` 1_003_005_006；`EDU_PARAM_ERROR` 1_003_000_000 | 新建排课计划（含时段规则） |
| API-074 | PUT | `/admin-api/edu/schedule-plan/update` | `edu:schedule:update` | EduSchedulePlanSaveReqVO | Boolean | `SCHEDULE_PLAN_NOT_EXISTS` 1_003_006_010；`CLASS_COURSE_NOT_EXISTS` 1_003_005_006 | 修改排课计划与时段规则 |
| API-075 | DELETE | `/admin-api/edu/schedule-plan/delete?id=` | `edu:schedule:delete` | id: Long | Boolean | `SCHEDULE_PLAN_NOT_EXISTS` 1_003_006_010 | 删除排课计划（已生成课次时拒绝） |
| API-076 | GET | `/admin-api/edu/schedule-plan/get?id=` | `edu:schedule:query` | id: Long | EduSchedulePlanRespVO | `SCHEDULE_PLAN_NOT_EXISTS` 1_003_006_010 | 排课计划详情（含时段规则） |
| API-077 | GET | `/admin-api/edu/schedule-plan/page` | `edu:schedule:query` | EduSchedulePlanPageReqVO（`classId`、`courseId`、`status` 可选） | PageResult<EduSchedulePlanRespVO>（含 `rules`、`generatedCount`，见 §2.1） | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 排课计划分页（`classId` 服务班级详情「排课信息」页签） |
| API-078 | POST | `/admin-api/edu/schedule-plan/generate?id=` | `edu:schedule:update` | id: Long | EduScheduleGenerateRespVO | `SCHEDULE_PLAN_EMPTY_RULE` 1_003_006_012；`SCHEDULE_PLAN_STATUS_INVALID` 1_003_006_011；`CLASS_COURSE_NOT_EXISTS` 1_003_005_006 | 按计划规则批量生成课次（冲突按 lesson.conflict.mode 处理；课程须在班级课程集合内） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

### 2.1 班级课表与班级排课信息的复用口径（ALTA-21，D-41）

班级详情页的「班级课表」「排课信息」两个页签**不新增接口**，复用本模块既有接口，只加可选过滤字段与聚合出参：

- `EduLessonCalendarReqVO` 增加可选 `classId`：为空时行为与现状一致（全校课表）；非空时只返回 `edu_lesson.class_id = ?` 且 `status != 2 已取消` 的课次（班级视角要看到「已停课 3」用于提示复课）。班级课表前端默认请求区间为当前周/月，单次区间 ≤62 天，超出返回 `EDU_PARAM_ERROR`。
- `EduLessonCalendarRespVO`（`classId` 非空时每个元素含）：`lessonId`、`classId`、`className`、`lessonDate`、`startTime`、`endTime`、`courseId`、`courseName`、`teacherId`、`teacherName`、`classroom`、`status`、`decCount`、`capacity`（= `reserve_capacity` 为 0 时取班级 `capacity`，否则取 `reserve_capacity`）、`reservedCount`（= `edu_reservation` 中 `biz_type = 1` 且 `target_id = lessonId` 且 `status IN (0 待确认, 1 已确认, 5 待审核)` 的行数——待确认与待审核同样占座，取消/爽约/已上课释放）、`openReserve`、`conflictFlag`。`reservedCount` 的 SQL 口径与 `API-071` 的 `reservedCount` 完全一致（共用同一查询片段，禁止两处各写一份）。
- `EduSchedulePlanPageReqVO` 增加可选 `classId`；`EduSchedulePlanRespVO` 增加两个聚合出参：`rules`（`List`，元素 `weekDay` / `startTime` / `endTime` / `classroom` / `teacherId`，按 `week_day, start_time` 升序）与 `generatedCount`（该计划已实际生成的课次数，`COUNT(edu_lesson WHERE schedule_id = plan.id AND deleted = 0)`，区别于计划字段 `lesson_count` 预排数量）。单页 ≤100 行，`rules` 与 `generatedCount` 各做一次 `IN` 批量查询，禁止 N+1。
- 排课计划段只读：写操作仍走 `API-073` / `API-074` / `API-078`，前端跳排课计划页完成。

### 2.2 班级排课信息页签的「课次」段（ALTA-21 追加，D-47 / D-48）

班级详情页「排课信息」页签的第二段列该班课次，支持行内修改与删除、批量删除。**全部复用本模块既有接口，不新增接口与权限点**：

- 列表：`API-064 GET /admin-api/edu/lesson/page`。`EduLessonPageReqVO` 增加三个可选字段 `classId`（Long）、`lessonDateFrom`、`lessonDateTo`（`LocalDate`，区间含端点，为空不限）；排序在 `classId` 非空时固定 `lesson_date DESC, start_time DESC, id DESC`。`EduLessonRespVO` 增加三个只读聚合出参：`expectedCount`（= `edu_class_student` 中该班 `status = 1 在读` 行数）、`capacity`（口径同 `API-065`：`reserve_capacity = 0` 取班级 `capacity`，否则取 `reserve_capacity`）、`reservedCount`（口径同 `API-071` 与 `API-065`，共用同一 SQL 片段）。三个聚合按当页 `lessonId` 做一次 `IN` 批量查询，禁止 N+1；单页上限 100 条。
- 修改：`API-061 PUT /admin-api/edu/lesson/update`（`EduLessonSaveReqVO`）；只改日期/开始结束时间/老师/教室时前端改走 `API-068 PUT /admin-api/edu/lesson/reschedule`，保留 `confirmConflict` 冲突二次确认（`LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013）。
- 删除：`API-062 DELETE /admin-api/edu/lesson/delete?id=`；批量删除由前端逐条调用，不新增批量接口（每次上限 100 条，逐条拿到错误码做跳过统计）。
- 名单：06 模块 `API-079 GET /admin-api/edu/lesson-student/list-by-lesson?lessonId=`，权限 `edu:attendance:query`（PERM-009）。

**改删的服务端兜底**（前端置灰只是体验，服务端是唯一权威）：

| 动作 | `status = 0 待上课` | `status = 1 已上课` | `status = 2 已取消` | `status = 3 已停课` |
|---|---|---|---|---|
| 修改（`API-061` 改动日期/时间/老师/教室，或 `API-068`） | 允许 | `LESSON_HAS_ATTENDANCE` 1_003_006_003 | `LESSON_STATUS_INVALID` 1_003_006_004 | `LESSON_STATUS_INVALID` 1_003_006_004（复课只改 `status` 的请求不受此限，见 `FR-05-06`） |
| 删除（`API-062`） | 允许 | `LESSON_HAS_ATTENDANCE` 1_003_006_003 | 允许 | 允许（`FR-05-13` 现状，见 `D-48`） |

- `API-061` 的判定按「本次请求是否改动了 `lesson_date` / `start_time` / `end_time` / `teacher_id` / `classroom` / `course_id`」区分：未改动这些字段的纯状态迁移（`0 → 3` 停课、`3 → 0` 复课、`0 → 2` 取消）沿用 `FR-05-06` 既有校验，不被本表拦截。
- 前端班级详情页对 `status = 3` 不提供删除入口（`D-48`），但服务端 `API-062` 保持 `FR-05-13` 既有语义不收紧。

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
- **课程必须来自班级课程集合（D-37）**：`class_id` 非空时，课次与排课计划关联的 `course_id` 必须存在于该班 `edu_class_course`（`TBL-26`）中，否则返回 `CLASS_COURSE_NOT_EXISTS` 1_003_005_006，课次/计划不落库；私教（`class_id` 为空）不受该约束。数据源接口为 04 模块 `API-058 GET /admin-api/edu/class/course-list?classId=`。

## 5. 生成课次规则（R4）

1. 计划必须有至少一条时段规则，否则 `generate` 返回 `SCHEDULE_PLAN_EMPTY_RULE` 1_003_006_012。
2. 按 `start_date` 到 `end_date` 逐日匹配 `week_day`；`exclude_holiday=true` 时跳过 `TBL-29 edu_holiday` 中登记的日期（表归 11-setting 维护，05 只读，见 `../11-setting/design.md`）。
3. 每条课次写 `schedule_id`、`class_id`（计划为私教时为 NULL）、`course_id`、`teacher_id`、`classroom`、`dec_count`（取计划 `dec_lessons`）。
4. 冲突检查按 `lesson.conflict.mode`：`all_warn` 写入 `conflict_result` 并返回告警；`teacher_hard` / `all_hard` 命中即整批不落库。
5. 单次生成上限 200 条，超出返回 `EDU_PARAM_ERROR` 1_003_000_000，0 条落库。
6. `class_id` 非空时，`course_id` 必须在该班 `edu_class_course` 集合内，否则返回 `CLASS_COURSE_NOT_EXISTS` 1_003_005_006，整批 0 条落库；私教计划（`class_id` 为空）跳过本条校验。
