# 12 私教约课 · 需求（PRD）

## 1. 业务目标

私教约课 = 老师安排自己的时间、不需要班级：学员对「老师的可约时段」预约，一对一到 1v3（D-34）。

## 2. 范围

- 私教约课 = 老师安排自己的时间、不需要班级：学员对「老师的可约时段」预约，一对一到 1v3（D-34）。
- 老师可约时间：按星期维护时段（`edu_teacher_available`），每条设上座上限 1-3；同一老师时段不重叠，唯一键 `(tenant_id, teacher_id, week_day, start_time)`。
- 机构代约：教务、顾问在后台为学员约私教，校验时段启用、上座未满、学员未重复约同一时段、学员已购该课程（有有效课时账户）。
- 生成无班级课次：预约确认后转课次，`edu_lesson.class_id` 为空、`course_id` 取学员所购课程、`teacher_id` 取时段老师、`dec_count` 取课程每次扣课数；点名按 `dec_count` 扣课。
- 与班级约课共用一张预约单 `edu_reservation`（`biz_type=2`）与同一套状态机；差异只在 `biz_type` 的分流校验（私教看时段上座上限，班级看班级容量）。
- 首发只做机构侧代约，家长端约老师后期接入（D-33）；本轮不做分享链接、二维码、免登录令牌、H5 报名页、家长端登录、在线支付。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-12-01 | 老师可约时间：按 `(teacher_id, week_day, start_time)` 唯一维护；同一老师时段重叠返回 `EDU_PARAM_ERROR` 1_003_000_000；`end_time` 必须晚于 `start_time`；`max_students` 取 1-3。 | AC-12-01 |
| FR-12-02 | 可约时段查询：按老师 + 日期返回该日可用时段与剩余名额（`max_students` 减当日已确认与待确认预约数），停用时段与已满时段不返回。 | AC-12-02 |
| FR-12-03 | 私教预约（`biz_type=2`）：时段必须存在且启用（否则 `TEACHER_AVAILABLE_NOT_EXISTS` 1_003_014_005）；上座已满返回 `RESERVATION_FULL` 1_003_014_002；同一学员同一时段重复约返回 `RESERVATION_DUPLICATE` 1_003_014_003；学员必须已购该课程。 | AC-12-03 |
| FR-12-04 | 价格与扣课：开单选价取 `edu_course_price.teacher_level` 对应档位；点名扣课取课次 `dec_count`（默认课程 `dec_lessons`），与班级课同一套扣课链（D-04）。 | AC-12-04 |
| FR-12-05 | 成课规则（D-35）：预约确认后判断该时段已确认人数是否达 `tutoring.min-students`（默认 1，约到就开）；达标记为生成课次——`edu_lesson`（`class_id` 为空、`schedule_id` 为空、`teacher_id` 取时段老师、`dec_count` 取课程 `dec_lessons`）+ `edu_lesson_student` 1-3 行（`join_reason=2`）；未达时按 `tutoring.under-capacity-policy`（空则继承 `reservation.under-capacity-policy`）在开课前 `tutoring.hold-hours` 做最终判定；预约记录 `lesson_id` 写生成的课次。 | AC-12-05 |
| FR-12-06 | 取消与爽约：开课前 `reservation.cancel-before-hours`（默认 4 小时）内可取消并释放名额；点名缺勤按 `attendance.absent.deduct` 决定是否扣课，预约记录置 `4 爽约`。与班级约课同一套规则。 | AC-12-06 |
| FR-12-07 | 来源渠道与操作者：与班级约课同表同规则，首发只允许 `channel=1`（机构代约）且 `operator_type=1`（员工），其它值返回 `EDU_PARAM_ERROR` 1_003_000_000（D-33）。 | AC-12-07 |
| FR-12-08 | 人数不满：`tutoring.under-capacity-policy` 覆盖租户值；取 2 时未达最低人数则时段对应课次置已取消、预约置已取消并写 `type=2` 冲正流水退课时；取 1 时按实际上座点名扣课（`OP-12` 默认 1，待 Jonny 拍板）。 | AC-12-08 |

## 4. 字段清单

### TBL-28 `edu_teacher_available`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `teacher_id` | `bigint` | NO | `NULL` | 老师编号 |
| `week_day` | `tinyint` | NO | `1` | 星期：1-7 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `max_students` | `tinyint` | NO | `1` | 该时段上座上限：1-3（1v1/1v2/1v3，D-34） |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |

## 5. 流程

```mermaid
flowchart LR
  A[老师维护可约时段] --> B[机构查可约时段与余量]
  B --> C[为学员代约 biz_type=2]
  C --> D[待确认]
  D --> E[确认]
  E --> F[转无班级课次 class_id 为空]
  F --> G[点名按 dec_count 扣课]
  D --> H[开课前取消，释放名额]
  X[家长端约老师：后期接入，本轮不做] -.-> D
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-12-01 | 同一老师周三 18:00-19:00 与 18:30-19:30 两条时段保存返回 `EDU_PARAM_ERROR`；`max_students=4` 被拒。 |
| AC-12-02 | 时段上座上限 2、已确认 1 条时查询返回剩余 1；再确认 1 条后该时段不再出现在可约列表。 |
| AC-12-03 | 用不存在或已停用的时段约课返回 `TEACHER_AVAILABLE_NOT_EXISTS` 1_003_014_005；满员再约返回 `RESERVATION_FULL`；同一学员同一时段重复约返回 `RESERVATION_DUPLICATE`；未购课学员预约被拒。 |
| AC-12-04 | 老师级别 1 与级别 2 的同一课程开单，取到不同价目行；点名扣课按课次 `dec_count` 写负流水，与班级课扣课流水结构一致。 |
| AC-12-05 | `tutoring.min-students=1` 时首个预约确认即生成课次：`edu_lesson.class_id` 为空、`teacher_id` 等于时段老师、`lesson_student` 行的 `consume_teacher_id` 等于该老师且 `join_reason=2`；改为 `2` 后单人预约不生成课次，第二人确认时才生成。 |
| AC-12-06 | 开课前 5 小时取消释放名额；点名缺勤且 `attendance.absent.deduct=true` 时扣 1 课时，预约记录状态为 4。 |
| AC-12-07 | 机构代约落库后 `channel=1`、`operator_type=1`；显式传 `channel=2` 或 `operator_type=2` 返回 `EDU_PARAM_ERROR` 1_003_000_000。 |
| AC-12-08 | `tutoring.under-capacity-policy=2`、`min-students=2`、时段只约到 1 人时，到 `tutoring.hold-hours` 判定点课次与预约置已取消并写 1 条 `type=2` 冲正流水；`=1` 时 1 人也开课并按实际 1 人扣课。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- `OP-03`（私教形态）已关闭：不进班级、1v2/1v3、按老师级别定价、按次扣课（D-22 / D-27）。
- `D-34`：班级约课与私教约课是两个模块，预约单共用一张表、用 `biz_type` 分流。
- `OP-11` 已关闭（D-35）：约课挂已存在课次，不再有独立的名额设置表。
- `OP-12`：私教 1v2/1v3 时段只约到 1 人时是否开课：A 开课（`tutoring.min-students` 默认 1，按实际上座扣课）；B 等满才开（`min-students` = 上座上限，未满按 `tutoring.under-capacity-policy` 处理）。文档按 A 写，待 Jonny 拍板（负责人：待 Jonny 拍板（不阻塞））

## 9. 六问逐条分析（Mika 2026-11-30 已定案）

每问保留两个候选方案与代价，结论均为已定，可直接据以实现。

### 9.1 Q1 业务形态：纯 1v1，还是允许 1v2 / 1v3？

| 选项 | 做法 | 代价 |
|---|---|---|
| A 纯 1v1 | 一个课次只服务 1 名学员 | 小组私教无法表达 |
| B 允许 1v2 / 1v3 | 一个课次 2–3 名学员，按人扣课 | 同一课次记多条课次学员与多条扣课流水 |

**推荐**：已定 B。私教课次 `class_id` 为空，`edu_lesson_student` 挂 1–3 行；人数上限写在课程 `max_students`（1/2/3）。

**影响面**：表：`edu_lesson_student` 一人一行；扣课与班课同一链路。

### 9.2 Q2 定价是否按老师级别（同一门课不同老师不同价）？

| 选项 | 做法 | 代价 |
|---|---|---|
| A 不按级别 | 一门课一套价目，老师不影响价格 | 同课不同级别老师无法差异化定价 |
| B 按老师级别多价目 | 价目增加 `teacher_level` 维度（初级/中级/高级） | 价目唯一键要加一列，开单先选老师再带出价格 |

**推荐**：已定 B。`edu_course_price.teacher_level`（0 不限 / 1 初级 / 2 中级 / 3 高级）；开单按选定老师带出对应价目。

**影响面**：表：`edu_course_price` 加 `teacher_level`；接口：价目列表按课程 + 级别过滤。

### 9.3 Q3 归类：独立课程类型，还是普通课程 + 班型=一对一？

| 选项 | 做法 | 代价 |
|---|---|---|
| A 独立课程类型 | 课程增加私教类型，独立菜单与列表 | 课程、价目、账户、点名都要按类型分支 |
| B 普通课程 + 班型=一对一 | 沿用 `edu_course`，`class_type=1 一对一` | 全链路复用，报表按班型过滤 |

**推荐**：已定 B。`class_type=1` 表示一对一，私教不新增课程类型。

**影响面**：表：`edu_course` 不加类型字段；接口与报表按 `class_type` 过滤。

### 9.4 Q4 排课：是否进班级？

| 选项 | 做法 | 代价 |
|---|---|---|
| A 不进班级，课次直接挂老师与学员 | `edu_lesson.class_id` 为空，学员挂课次学员表 | 排课走老师日历，冲突按老师 + 教室 |
| B 建「1 人班」复用班级 | 一名学员一个班，容量 1 | 班级列表被大量 1 人班污染，私教仍占班级容量 |

**推荐**：已定 A。私教课次 `class_id` 为空，不占班级容量，但占老师时间（冲突判定按老师 + 教室）。

**影响面**：表：`class_id` 可空、`edu_lesson_student.class_id` 可空；接口：排课支持无班级课次。

### 9.5 Q5 扣课：按次扣 1 课时，还是按时长折算？

| 选项 | 做法 | 代价 |
|---|---|---|
| A 按课次 `dec_count` 扣 | 课次上写这次扣几课时，默认 1 | 一次上 2 节填 2，补课扣 0.5 也能表达 |
| B 按时长折算 | 45/60/90 分钟按比例折算 | 每次都要换算，取整规则要额外定义 |

**推荐**：已定 A。扣课以 `edu_lesson.dec_count` 为准，私教默认 1，连上 2 节填 2；账户流水仍支持 1 位小数。

**影响面**：表：`edu_lesson.dec_count decimal(4,1)`；`edu_lesson_consume.lessons decimal(8,1)`。

### 9.6 Q6 与现有模型的结合点（逐项：复用 / 新增字段）？

| 选项 | 做法 | 代价 |
|---|---|---|
| A 复用为主 + 账户加 `teacher_id` | 课程、价目、排课、点名、订单、报表不加分支；账户多一个老师维度 | 唯一键从 2 列变 3 列 |
| B 局部新增 `is_private` 标识 | 班级或课次加私教标识 | 多一个冗余字段，需在分班与排课时同步维护 |

**推荐**：已定 A。账户唯一键 `(tenant_id, student_id, course_id, teacher_id)`；私教识别口径为「`class_type=1` 且 `max_students` 在 1–3」。

**影响面**：见下表逐项。

### 9.7 结合点汇总表

| 模块 | 结论 | 说明 |
|---|---|---|
| 课程 `edu_course` | 复用 + 新增字段 | `class_type=1`、`max_students` 1–3、`dec_lessons` 默认扣课数 |
| 价目 `edu_course_price` | 复用 + 新增字段 | `teacher_level` 0–3；同课程同级别多条价目按 `name` 区分 |
| 班级 `edu_class` | 不使用 | 私教不进班级，`edu_lesson.class_id` 为空 |
| 排课 `edu_lesson` / 课次学员 | 复用 | 课次挂 `teacher_id` 与 `dec_count`；学员挂 `edu_lesson_student`，一人一行 |
| 点名 `edu_lesson_student` | 复用 | 按课次提交签到表；请假/缺勤按 D-05 扣课 |
| 课时账户 `edu_student_course` | 复用 + 新增字段 | 唯一键 `(student_id, course_id, teacher_id)`：班课 `teacher_id=0`，私教按老师各自建账 |
| 课次老师 `edu_lesson_teacher` | 新增 | 一课多师；`commission` 记本次课时费，按老师级别取默认值 |
| 订单 `edu_order` | 复用 | `sale_mode=3 一对一`，开单校验同一账户内形态一致（D-17） |
| 报表 / 数据中心 | 复用 | 按 `class_type=1` 与 `max_students` 过滤，不新增字段 |

### 9.8 已定案清单

| 编号 | 问题 | 默认执行 |
|---|---|---|
| OP-03.1 | Q1 业务形态：纯 1v1，还是允许 1v2 / 1v3？ | 已定 B |
| OP-03.2 | Q2 定价是否按老师级别（同一门课不同老师不同价）？ | 已定 B |
| OP-03.3 | Q3 归类：独立课程类型，还是普通课程 + 班型=一对一？ | 已定 B |
| OP-03.4 | Q4 排课：是否进班级？ | 已定 A |
| OP-03.5 | Q5 扣课：按次扣 1 课时，还是按时长折算？ | 已定 A |
| OP-03.6 | Q6 与现有模型的结合点（逐项：复用 / 新增字段）？ | 已定 A |

六问结论已拆进 03 课程（`sale_mode`/`price_type`）、04 班级（`class_type=1`）、05 排课（冲突规则）、06 点名（扣课）、08 订单（形态校验）、09 账户（唯一键），本文件保留为决策记录。

## 10. 与参考系统的差异及理由

本模块三项口径与参考系统（xue.yunvip123.com）不同，均为 Jonny 2026-11-30 已定案，不因参考系统不同而改。

| 项 | 参考系统 | 我们的口径 | 理由 |
|---|---|---|---|
| 私教形态 | 一对一课程自动建一对一班级 | 私教不进班级：课次 `class_id` 为空，1v2/1v3 挂课次学员 | 临时课、代课、合班频繁，建班级会让班级列表被 1 人班污染（D-22 / D-27） |
| 老师级别定价 | 无老师级别维度（调研未发现） | `edu_course_price.teacher_level` 1/2/3 分档，0 = 不限 | 同课不同级别老师课时费不同，价格要能分开（D-22） |
| 扣课口径 | 按课程总课时 | 按课次 `dec_count`，默认取课程、可逐次改（1/2/0.5） | 同课程不同课次时长与工作量不同（D-25 / D-26） |

参考系统有独立约课 / 在线选班业务，我们已纳入首发（D-31），但首发只做机构侧代约/代选班（D-33），家长端自助后期接入。
