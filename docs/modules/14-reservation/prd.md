# 14 班级约课 · 需求（PRD）

## 1. 业务目标

班级约课 = 学员对**已存在的课次**占座：课次由排课计划生成，教务在课次上开放约课（`edu_lesson.open_reserve` / `reserve_capacity` / `max_per_student`），学员由教务代约（D-31、D-35）。

## 2. 范围

- 班级约课 = 学员对**已存在的课次**占座：课次由排课计划生成，教务在课次上开放约课（`edu_lesson.open_reserve` / `reserve_capacity` / `max_per_student`），学员由教务代约（D-31、D-35）。
- 本模块只有一张业务表 `edu_reservation`（`biz_type=1`）：`target_id` 指向课次 `edu_lesson.id`；不再有「约课计划 / 名额设置」表，可约资源就是课次本身（`OP-11` 关闭）。
- 页面含两部分：课次开放设置（按班级 + 日期范围批量勾选课次、设可约人数与每生上限）与预约单列表（代约、取消、审核、导出）。
- 约课成功后按 `reservation.auto-join-lesson` 决定路径：`true` 直接确认并在 `edu_lesson_student` 落一行（`join_reason=2`）；`false` 进 `5 待审核`，由 `edu:reservation:approve` 审核后入课。
- 人数不满按 `reservation.under-capacity-policy` 三档处理：1 照常上课（默认）/ 2 自动取消课次并退回课时 / 3 只提醒不取消（D-36）。
- 来源渠道与操作者：预约单记 `channel`（1 机构代约 / 2 家长自助 / 3 小程序 / 4 开放接口）与 `operator_id` + `operator_type`（1 员工 / 2 家长 / 3 学员本人）；首发只产生 `channel=1`、`operator_type=1`（D-33）。
- 首发只做机构侧：家长端自助后期接入，本轮不做分享链接、二维码、免登录令牌、H5 报名页、家长端登录、在线支付、家长自助改期。
- 私教约课不属本模块：一对一到 1v3 由 `12-tutoring` 负责，预约单共用同一张 `edu_reservation`（`biz_type=2`，`target_id` 指向 `edu_teacher_available.id`）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-14-01 | 课次开放设置：在课次上写 `open_reserve`（0/1）、`reserve_capacity`（0 = 取班级容量，1-500）、`max_per_student`（1-10）；批量设置按班级 + 日期范围筛选课次，已开课的课次不允许改（返回 `LESSON_STATUS_INVALID` 1_003_006_003）。 | AC-14-01 |
| FR-14-02 | 可约前置校验：`reservation.enabled=true`（否则返回 `RESERVATION_NOT_OPEN` 1_003_014_006）；课次 `open_reserve=1`、`status=0 待上课`、开课时间未过；任一不满足返回 `RESERVATION_NOT_OPEN`。 | AC-14-02 |
| FR-14-03 | 容量与每生上限：已占名额 = 该课次 `status in (0,1,5)` 的预约数，达到 `reserve_capacity`（0 时取班级 `capacity`）返回 `RESERVATION_FULL` 1_003_014_002；同一学员该课次已达 `max_per_student` 返回 `RESERVATION_DUPLICATE` 1_003_014_003。 | AC-14-03 |
| FR-14-04 | 重复约课由库层兜底：唯一键 `uk_tenant_biz_target_student(tenant_id, biz_type, target_id, student_id)` 命中即返回 `RESERVATION_DUPLICATE`。 | AC-14-04 |
| FR-14-05 | 入课两条路径：`reservation.auto-join-lesson=true` 时创建即 `1 已确认` 并写 `edu_lesson_student`（`lesson_id`、`student_id`、`join_reason=2`、`consume_course_id` 取学员该班有效账户课程）；`false` 时置 `5 待审核`，审核接口置 `1 已确认` 并写同一行，审核人记 `operator_id`。 | AC-14-05 |
| FR-14-06 | 可约课程：只允许该班关联课程（`edu_class_course`）中、学员有有效课时账户（`edu_student_course.remaining_lessons > 0`）的课程；未购买的课程不可选。 | AC-14-06 |
| FR-14-07 | 取消：开课前 `reservation.cancel-before-hours` 小时外可取消（0 = 不限制），取消后置 `2 已取消` 并释放名额；已入课且未点名的同时删除对应 `edu_lesson_student` 行，已点名的返回 `RESERVATION_STATUS_INVALID` 1_003_014_001。 | AC-14-07 |
| FR-14-08 | 爽约与扣课：点名把该学员置 `4 缺勤` 时预约置 `4 爽约`；是否扣课取 `attendance.absent.deduct` 与 `reservation.no-show-deduct` 的交集，两个都开才扣。 | AC-14-08 |
| FR-14-09 | 人数不满三档（D-36）：到开课前 `reservation.under-capacity-check-hours` 时统计已确认人数，比较基准为课次 `min_students`（0 时取班级 `min_open_students`）；`1` 照常上课、`2` 课次置 `2 已取消`、已约学员置 `2 已取消` 并写 `type=2` 冲正流水退课时、发站内通知、`3` 只发提醒不改状态；两类约课共用预约单，`biz_type=1` 时 `target_id` 必须是存在的课次，`biz_type=2` 时必须是可约时段（`12-tutoring` 校验）。 | AC-14-09 |

## 4. 字段清单

### TBL-27 `edu_reservation`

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

## 5. 流程

```mermaid
flowchart TD
  A[排课计划生成课次] --> B[课次开放约课设置<br/>open_reserve / reserve_capacity / max_per_student]
  B --> C[教务代约 biz_type=1 target_id=课次]
  C --> D{reservation.auto-join-lesson}
  D -->|true| E[1 已确认 + 写 edu_lesson_student join_reason=2]
  D -->|false| F[5 待审核]
  F --> G[edu:reservation:approve 审核] --> E
  E --> H[点名：出勤/缺勤/请假]
  H --> I[扣课流水 type=1]
  C --> J[取消：cancel-before-hours 内]
  J --> K[2 已取消，释放名额]
  E --> L{开课前 under-capacity-check-hours}
  L -->|policy=2 未达 min-students| M[课次与预约置已取消 + type=2 冲正]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-14-01 | 对已开课课次批量开放约课返回 `LESSON_STATUS_INVALID` 1_003_006_003；`reserve_capacity=0` 保存后按班级容量 20 计算；`max_per_student=11` 被拒。 |
| AC-14-02 | `reservation.enabled=false` 时约课返回 `RESERVATION_NOT_OPEN` 1_003_014_006；`open_reserve=0` 的课次同样返回该错误码。 |
| AC-14-03 | `reserve_capacity=2` 的课次已有 2 条已确认预约，第 3 条返回 `RESERVATION_FULL` 1_003_014_002；同一学员第 2 次约同一课次（`max_per_student=1`）返回 `RESERVATION_DUPLICATE` 1_003_014_003。 |
| AC-14-04 | 同一学员同一课次并发提交 5 次，库层唯一键只留 1 条，其余返回 `RESERVATION_DUPLICATE`。 |
| AC-14-05 | `auto-join-lesson=true` 时代约成功即生成 1 行 `edu_lesson_student`（`join_reason=2`）；改为 `false` 后新预约状态为 `5 待审核`，未经审核不产生课次学员行，审核后状态为 `1 已确认`。 |
| AC-14-06 | 约一门该班未关联的课程被拒；学员该课程账户 `remaining_lessons=0` 时同样被拒。 |
| AC-14-07 | 开课前 5 小时（`cancel-before-hours=4`）可取消并释放名额；开课前 1 小时取消返回 `RESERVATION_STATUS_INVALID`；已点名后取消返回同一错误码。 |
| AC-14-08 | `attendance.absent.deduct=true` 且 `reservation.no-show-deduct=true` 时点名缺勤扣 `dec_count`；任一为 `false` 时不扣，预约仍置 `4 爽约`。 |
| AC-14-09 | `under-capacity-policy=1` 时 1 人预约照常上课（课次 `min_students=0` 回退班级 `min_open_students=1`）；`=2` 且 `min-students` 未达时课次置已取消、预约置已取消、写 1 条 `type=2` 冲正流水；`=3` 时只发提醒，课次与预约状态不变。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- `M17`：`OP-08` 裁决约课纳入首发；`D-34` 后本模块只做班级约课，私教约课在 `12-tutoring`。
- `OP-10` 已关闭（D-33）：首发只做机构侧代约，家长端后期接入；预留 `channel`、`operator_type` 与 `/edu/app-api/reservation/*` 契约占位。
- `OP-11` 已关闭（D-35）：删除 `edu_reservation_plan`，约课挂已存在课次，`edu_lesson` 加 `open_reserve` / `reserve_capacity` / `max_per_student`。
- 配置项 11 项（`D-36`）：租户级 8 项 `reservation.*`、私教级 3 项 `tutoring.*`、课次级 3 列在 `edu_lesson`。
- `OP-12`：私教 1v2/1v3 时段只约到 1 人时是否开课：A 开课（`tutoring.min-students` 默认 1，按实际上座扣课）；B 等满才开（`min-students` = 上座上限，未满按 `tutoring.under-capacity-policy` 处理）。文档按 A 写，待 Jonny 拍板（负责人：待 Jonny 拍板（不阻塞））
