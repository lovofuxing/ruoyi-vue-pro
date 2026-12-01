# 04 班级与分班 · 需求（PRD）

## 1. 业务目标

班级：课程（多选，至少 1 门）、名称、班主任、教室、容量、状态；不含计划起止日期（实际由排课与结课决定，「预排课次」是展示值不作计划字段）。班级选中的课程就是「这个班能排哪些课」的范围；学员按报名课程判断能不能进这个班。

## 2. 范围

- 班级：课程多选、名称、班主任、教室、容量、状态；不再设主课程（D-37）。课程与班级在同一张表单里提交，没有独立的「关联课程」页签。
- 班级级教学参数 8 项：每次扣减课时、每次授课课时、单次时长、开课人数下限、请假扣课模式、未到是否扣课、是否允许被约/被选、是否可超额；取值为 0 时回退课程默认值，班级级非 0 值覆盖课程级。
- 分班：学员加入/移出班级、容量校验、重复校验、入班资格校验；转班、退班、结课。
- 入班资格（v4.3 修正）：按 `reason` 分口径校验报名课程；报名与转班占容量，补课与试听不占容量。
- 分班与订单解耦的边界（v4.3 修正）：分班不读订单金额、不要求订单与班级绑定；只判断「学员是否已报名该课程」，判定来源是课时账户或已支付订单明细。
- `edu_class_student` 保留 `consume_course_id`（默认消费课程，点名按它扣课）与 `reason`（报名/补课/试听/转班）。
- 班级不承担扣课职责：扣哪门课由课次学员的实际消费课程决定（D-26、D-28）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-04-01 | 班级新增/编辑：课程多选必填，至少 1 门、最多 50 门，每门必须存在且启用；容量 1–500，默认取 `class.default-capacity`（20）。 | AC-04-01、AC-04-11 |
| FR-04-02 | 分班：入班必须指定 `consume_course_id`（默认消费课程）与 `reason`；按 `reason` 校验报名课程（见表下说明），不通过返回 `CLASS_COURSE_NOT_ENROLLED`；容量已满返回 `CLASS_FULL`，重复分班返回 `CLASS_STUDENT_DUPLICATE`。 | AC-04-02、AC-04-03、AC-04-12、AC-04-14 |
| FR-04-03 | 转班：从 A 班移到 B 班，原记录置为已转出，新记录写入目标班，两步在同一事务；只允许转同课程，`consume_course_id` 转班前后不变，目标班课程集合必须包含该课程。 | AC-04-04、AC-04-13 |
| FR-04-04 | 退班：学员退出班级，历史点名与课消不变。 | AC-04-05 |
| FR-04-05 | 结课：班级 `1 开课中 → 2 已结课`，结课后不可排新课次。 | AC-04-06 |
| FR-04-06 | 入班与订单解耦：不要求先买后分、不校验订单金额与班级绑定；只判断「学员是否已报名该课程」（课时账户 ∪ 已支付订单明细）。报名与转班要求已报名；试听不校验；补课只校验所补那门课。 | AC-04-07 |
| FR-04-07 | 入班原因：`reason` 取 1 报名 / 2 补课 / 3 试听 / 4 转班；补课与试听不占容量，报名与转班占容量。校验口径：报名看班级课程集合、补课看所补课程、试听不校验、转班看目标班集合且课程不变。 | AC-04-08、AC-04-12、AC-04-13、AC-04-14 |
| FR-04-08 | 不做主班标识：一个学员可同时在多个班；班级只表达归属，扣课以课次学员的实际消费课程为准（D-28）。 | AC-04-09 |
| FR-04-10 | 班级课程集合（D-37）：一个班挂 1–50 门课，`edu_class_course` 保存 `(class_id, course_id)`、可选的每次扣课数与排序；该集合即该班可排课的课程范围；`edu_class` 不再有课程字段。 | AC-04-11 |
| FR-04-09 | 班级教学参数 8 项按「班级非 0 值覆盖课程默认值」取值：`deduct_lessons`、`teach_lessons`、`lesson_minutes`、`min_open_students`、`leave_deduct_mode`、`absent_deduct`、`allow_online_select`（语义：该班是否允许被约/被选，D-33）、`capacity_overflow`（D-29）；保存时校验范围，`lesson_minutes` 取 30–300、`min_open_students` 取 0–500、`leave_deduct_mode` 取 0/1/2。 | AC-04-10 |

FR-04-02 / FR-04-07 的 `reason` 校验口径：

| `reason` | 校验什么 | 不通过 |
|---|---|---|
| 1 报名 | 学员已报名该班课程集合中的至少 1 门 | `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007 |
| 2 补课 | 学员已报名 `consume_course_id` 这门课；该课程不要求在本班集合内 | `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007 |
| 3 试听 | 不校验报名课程 | — |
| 4 转班 | 只转同课程；目标班集合含 `consume_course_id`，且学员已报名该课程 | `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007 |

## 4. 字段清单

### TBL-07 `edu_class`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | 班级名称 |
| `teacher_id` | `bigint` | YES | `NULL` | 班主任/授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `capacity` | `int` | NO | `20` | 容量 |
| `deduct_lessons` | `decimal(4,1)` | NO | `0.0` | 每次扣减课时；0 = 取课程 dec_lessons |
| `teach_lessons` | `decimal(4,1)` | NO | `0.0` | 每次授课课时（课酬结算口径）；0 = 取课程 |
| `lesson_minutes` | `int` | NO | `0` | 单次上课时长（分钟）；0 = 取课程 |
| `min_open_students` | `int` | NO | `0` | 开课人数下限；0 = 不限制 |
| `leave_deduct_mode` | `tinyint` | NO | `0` | 请假扣课时：0 不扣 1 扣 2 部分免扣（免扣比例取课程） |
| `absent_deduct` | `bit(1)` | NO | `b'1'` | 未到是否扣课时：1 扣 0 不扣 |
| `allow_online_select` | `bit(1)` | NO | `b'0'` | 该班是否允许被约/被选：1 允许 0 不允许（后台代选与将来家长端同一判定，D-33） |
| `capacity_overflow` | `tinyint` | NO | `0` | 超额限制：0 不可超额 1 可超额（超额比例取课程） |
| `status` | `tinyint` | NO | `0` | 状态：0招生中 1开课中 2已结课 3已取消 |

本版删除 `course_id`：班级不再设主课程，课程全部落 TBL-26（D-37）。

### TBL-08 `edu_class_student`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `consume_course_id` | `bigint` | NO | `0` | 默认消费课程：点名按此课程扣课 |
| `reason` | `tinyint` | NO | `1` | 入班原因：1报名 2补课 3试听 4转班 |
| `join_date` | `date` | NO | `NULL` | 入班日期 |
| `quit_date` | `date` | YES | `NULL` | 退班/转班日期 |
| `status` | `tinyint` | NO | `1` | 状态：1在读 2已转出 3已退班 |

### TBL-26 `edu_class_course`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 该班该课程的每次扣课数；0 = 取课程 dec_lessons |
| `sort` | `int` | NO | `0` | 排序 |

本版删除 `is_primary`：不再设主课程标记（D-37）。一个班级在 TBL-26 至少 1 行。

## 5. 流程

```mermaid
flowchart LR
  A[建班 0 招生中（含 1-50 门课程）] --> B[分班（按 reason 校验报名课程）]
  B --> C[开班 1 开课中]
  C --> D[排课 05（课程限班级课程集合）]
  C --> E[转班（同课程）]
  C --> F[退班]
  C --> G[结课 2]
  A --> H[取消 3]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-04-01 | 保存班级时课程选 0 门返回 `EDU_PARAM_ERROR` 1_003_000_000，不落库；选 2 门（数学、语文）保存成功，`edu_class_course` 落 2 行且 `edu_class` 表无课程列；容量填 0 或 501 返回 `EDU_PARAM_ERROR`。 |
| AC-04-02 | `reason=1 报名`：学员未报名该班任何课程 → `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007，不落库；已报名其中 1 门 → 成功；容量 20 的班已有 20 名报名学员时第 21 名报名学员 → `CLASS_FULL` 1_003_005_002。 |
| AC-04-03 | 同一学员重复分入同一班级返回 `CLASS_STUDENT_DUPLICATE` 1_003_005_001。 |
| AC-04-04 | 转班成功后，A 班人数减 1、B 班人数加 1，学员历史点名记录仍指向 A 班课次，`consume_course_id` 与转班前一致。 |
| AC-04-05 | 退班后该学员不再出现在点名名单，历史课消流水不变。 |
| AC-04-06 | 对已结课班级排课返回 `CLASS_STATUS_INVALID` 1_003_005_004。 |
| AC-04-07 | 未报名任何课程的学员以 `reason=1` 报名被拒（`CLASS_COURSE_NOT_ENROLLED`）；改以 `reason=3 试听` 入班成功；点名按该行 `consume_course_id` 扣该课程账户（余额可为负，按 09 模块负余额规则）。 |
| AC-04-08 | `reason=2 补课` 的学员入满员班成功（不占容量）；`reason=1 报名` 入满员班返回 `CLASS_FULL` 1_003_005_002。 |
| AC-04-11 | 新建班级选数学与语文两门课 → `edu_class_course` 2 行、`edu_class` 无课程字段；排课计划可选两门课中的任意一门；重复提交同一课程返回 `CLASS_COURSE_DUPLICATE` 1_003_005_005；班级列表「课程」列显示「数学 等 2 门」。 |
| AC-04-09 | 不做主班：同一学员可同时在多个班，入班不校验同课程唯一性；班级列表无主班标识，学员详情按班级逐条展示（D-28）。 |
| AC-04-10 | 班级 `deduct_lessons=0` 时点名按课程 `dec_lessons` 扣课；填 2 时同一课次扣 2 课时；`leave_deduct_mode` 填 3 保存返回 `EDU_PARAM_ERROR` 1_003_000_000。 |
| AC-04-12 | 补课口径：班级课程集合 = {英语}，学员已报名数学并补该班数学课次 → 成功（`CLASS_COURSE_NOT_ENROLLED` 不触发）；同一学员补该班语文课次 → `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007。 |
| AC-04-13 | 转班同课程（Jonny 例）：A = {数学, 语文}、B = {语文}，学员报名语文且在 B → 转入 A 成功，`consume_course_id` 仍为语文；反向：学员只报名数学、在 A → 转 B → `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007；转班请求体不含课程字段，传了也不生效。 |
| AC-04-14 | 试听口径：学员未报名任何课程 → `reason=3` 入班成功，`edu_class_student` 落 1 行且 `reason=3`；后端不做报名校验，前端显示提示「试听学员，不校验报名课程」。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- v4.1 修正 4：撤销「订单-分班强制关联」，补 `consume_course_id` 与 `reason` 两列；不做主班标识（D-28；`OP-06` 已关闭）。
- v4.3 修正（本票，D-37 / D-38）：删除班级主课程 `edu_class.course_id` 与 `edu_class_course.is_primary`；课程随基本信息多选提交；`API-059 /update-courses` 作废；入班按 `reason` 校验报名课程；转班独立为 `API-079` 且不接受课程字段。
