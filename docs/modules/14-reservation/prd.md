# 14 班级约课 · 需求（PRD）

## 1. 业务目标

班级约课 = 学员对**班级**上课：机构为某班开放名额设置，学员（由教务代操作）在开放时段预约，满班后转课次（D-34）。

## 2. 范围

- 班级约课 = 学员对**班级**上课：机构为某班开放名额设置，学员（由教务代操作）在开放时段预约，满班后转课次（D-34）。
- 名额设置：绑定班级（`class_id` 必填）+ 星期 + 时段 + 教室 + 生效起止 + 可约人数 + 每名学员上限，发布后接受约课（D-31）。
- 发布 / 关闭：草稿可编辑，发布后不接受改动，关闭后不再接受新约课，已约记录保留。
- 机构代约：教务在后台为学员约课，校验班级、课程、容量、每名学员上限与重复约课；课程取自该班关联课程（`edu_class_course`，D-30）。
- 来源渠道与操作者：预约单记 `channel`（1 机构代约 / 2 家长自助 / 3 小程序 / 4 开放接口）与 `operator_id` + `operator_type`（1 员工 / 2 家长 / 3 学员本人）；首发只产生 `channel=1`、`operator_type=1`（D-33）。
- 首发只做机构侧：家长端自助后期接入，本轮不做分享链接、二维码、免登录令牌、H5 报名页、家长端登录、在线支付、家长自助改期。
- 与排课、点名、扣课打通：约课记录转课次后由点名扣课，扣课仍按 `lesson_student.consume_course_id` 与 `consume_teacher_id`。
- 私教约课不属本模块：一对一到 1v3 由 `12-tutoring` 负责，预约单共用同一张 `edu_reservation`（`biz_type=2`）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-14-01 | 名额设置：`class_id` 必填且班级存在、未结课（否则 `CLASS_NOT_EXISTS` 1_003_005_000 / `CLASS_STATUS_INVALID` 1_003_005_004）；`week_day` 1-7；`start_time < end_time`；`start_date ≤ end_date`；`capacity` 1-500；`max_per_student` 1-10。 | AC-14-01 |
| FR-14-02 | 发布与关闭：只有 `0 草稿` 可发布为 `1 已发布`；只有 `1 已发布` 可关闭为 `2 已关闭`；已发布设置不可改班级与时段，只能关闭后新建。 | AC-14-02 |
| FR-14-03 | 机构代约（`biz_type=1`）：校验名额设置已发布、`reserve_date` 在生效期内、星期匹配、班级容量未满、该学员未重复约同一时段、所选课程属于该班关联课程；成功后 `status=0 待确认`。 | AC-14-03 |
| FR-14-04 | 来源渠道与操作者（D-33）：预约单必写 `channel`（1 机构代约 / 2 家长自助 / 3 小程序 / 4 开放接口）与 `operator_id` + `operator_type`（1 员工 / 2 家长 / 3 学员本人）；首发只允许 `channel=1` 且 `operator_type=1`，传其它值返回 `EDU_PARAM_ERROR` 1_003_000_000。 | AC-14-04 |
| FR-14-05 | 取消：开课前 `reservation.cancel-before-hours`（默认 4 小时）内可取消，超时返回 `RESERVATION_PLAN_STATUS_INVALID`；取消后名额释放。 | AC-14-05 |
| FR-14-06 | 班级可约课程：返回该班关联课程中、学员有有效课时账户的课程（`edu_class_course` 交集 `edu_student_course`），未购买的课程不可选。 | AC-14-06 |
| FR-14-07 | 转课次：约课记录可一键转课次，写 `lesson_id` 并把记录置 `3 已上课`；课次 `class_id` 取名额设置的班级，课次学员行由 `student_id` + 所选课程 + 老师生成，扣课在点名时发生。 | AC-14-07 |
| FR-14-08 | 爽约：课次点名后该学员 `status=4 爽约` 时，约课记录置 `4 爽约`；爽约是否扣课沿用 `attendance.absent.deduct`。 | AC-14-08 |
| FR-14-09 | 两类约课共用预约单：`biz_type=1` 时 `class_id` 必填、`teacher_available_id` 必须为空；`biz_type=2` 时相反（由 `12-tutoring` 校验），违反返回 `EDU_PARAM_ERROR` 1_003_000_000（D-34）。 | AC-14-09 |

## 4. 字段清单

### TBL-27 `edu_reservation_plan`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | 名额设置名称 |
| `class_id` | `bigint` | NO | `0` | 班级编号：必填，0 视为未指定，接口层拒绝 |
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

### TBL-28 `edu_reservation`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `biz_type` | `tinyint` | NO | `1` | 约课类型：1 班级约课 2 私教约课（D-34） |
| `plan_id` | `bigint` | NO | `0` | 班级约课名额设置编号；私教约课为 0 |
| `class_id` | `bigint` | YES | `NULL` | 班级编号：班级约课必填，私教约课为空 |
| `teacher_available_id` | `bigint` | YES | `NULL` | 私教可约时段编号：私教约课必填，班级约课为空 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `0` | 课程编号：班级约课取该班课程，私教约课取学员所购课程 |
| `teacher_id` | `bigint` | NO | `0` | 老师编号：私教约课必填，班级约课取课次老师 |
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

## 5. 流程

```mermaid
flowchart LR
  A[选班级建名额设置] --> B[发布]
  B --> C[机构代约：选学员与该班课程]
  C --> D[待确认 channel=1 / operator_type=1]
  D --> E[转课次，class_id 取班级]
  E --> F[点名扣课]
  D --> G[开课前取消，释放名额]
  B --> H[关闭]
  X[家长端自助：后期接入，本轮不做] -.-> D
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-14-01 | 新建名额设置不填班级返回 `EDU_PARAM_ERROR`；填已结课班级返回 `CLASS_STATUS_INVALID` 1_003_005_004；`start_time=18:00`、`end_time=17:00` 返回 `EDU_PARAM_ERROR`；`capacity=0` 同样被拒。 |
| AC-14-02 | 草稿可改班级与时段；已发布改时段返回 `RESERVATION_PLAN_STATUS_INVALID` 1_003_014_001；关闭后新约课返回同一错误码。 |
| AC-14-03 | 满员时段再约返回 `RESERVATION_FULL` 1_003_014_002；同一学员同一日期重复约返回 `RESERVATION_DUPLICATE` 1_003_014_003；约不属于该班的课程被拒。 |
| AC-14-04 | 机构代约落库后 `channel=1`、`operator_type=1`、`operator_id` 为当前登录用户；显式传 `channel=2` 或 `operator_type=2` 返回 `EDU_PARAM_ERROR` 1_003_000_000；`/edu/app-api/reservation/*` 本轮无实现（契约占位）。 |
| AC-14-05 | 开课前 5 小时可取消，取消后名额 -1；开课前 1 小时取消被拒。 |
| AC-14-06 | 学员只买了该班两门课中的一门时，可约课程列表只返回已购那一门；一门未买时列表为空且无法提交预约。 |
| AC-14-07 | 约课记录转课次后 `lesson_id` 非 0、记录状态为 3、课次 `class_id` 等于名额设置的班级，课次学员行课程与所选课程一致。 |
| AC-14-08 | 点名把该学员标为缺勤且 `attendance.absent.deduct=true` 时扣 1 课时，约课记录状态变 4。 |
| AC-14-09 | 提交 `bizType=1` 但不传 `classId` 返回 `EDU_PARAM_ERROR`；提交 `bizType=1` 同时传 `teacherAvailableId` 同样返回 `EDU_PARAM_ERROR`。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- `M17`：OP-08 裁决纳入首发；`D-34` 后本模块只做班级约课，私教约课移到 `12-tutoring`。
- `OP-10` 已关闭（D-33）：首发只做机构侧代约，家长端后期接入；预留 `channel`、`operator_type` 与 `/edu/app-api/reservation/*` 契约占位。
- `OP-11`：名额设置与排课计划字段重叠，待 Jonny 决定是否合并；文档按「保留两张」写。
