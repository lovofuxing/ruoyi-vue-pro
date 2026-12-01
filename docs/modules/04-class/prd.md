# 04 班级与分班 · 需求（PRD）

## 1. 业务目标

班级：课程、名称、班主任、教室、容量、状态；不含计划起止日期（实际由排课与结课决定，「预排课次」是展示值不作计划字段）。

## 2. 范围

- 班级：课程、名称、班主任、教室、容量、状态；不含计划起止日期（实际由排课与结课决定，「预排课次」是展示值不作计划字段）。
- 班级级教学参数 8 项：每次扣减课时、每次授课课时、单次时长、开课人数下限、请假扣课模式、未到是否扣课、是否允许被约/被选、是否可超额；取值为 0 时回退课程默认值，班级级非 0 值覆盖课程级。
- 分班：学员加入/移出班级、容量校验、重复校验；转班、退班、结课。
- 分班与订单解耦（v4.1 修正 4）：入班只表达「谁在这个班上这门课」，不校验是否买过、买了多少。
- `edu_class_student` 增 `consume_course_id`（默认消费课程，点名按它扣课）与 `reason`（报名/补课/试听/转班）。
- 班级不承担扣课职责：扣哪门课由课次学员的实际消费课程决定（D-26、D-28）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-04-01 | 班级新增/编辑：课程必填且启用；容量 1–500，默认取 `class.default-capacity`（20）。 | AC-04-01 |
| FR-04-02 | 分班：入班必须指定 `consume_course_id`（默认消费课程）与 `reason`；容量已满返回 `CLASS_FULL`，重复分班返回 `CLASS_STUDENT_DUPLICATE`。 | AC-04-02、AC-04-03 |
| FR-04-03 | 转班：从 A 班移到 B 班，原记录置为已转出，新记录写入目标班，两步在同一事务。 | AC-04-04 |
| FR-04-04 | 退班：学员退出班级，历史点名与课消不变。 | AC-04-05 |
| FR-04-05 | 结课：班级 `1 开课中 → 2 已结课`，结课后不可排新课次。 | AC-04-06 |
| FR-04-06 | 分班与订单解耦（v4.1 修正 4）：分班不校验订单、不要求先买后分；点名按该行 `consume_course_id` 决定扣哪门课的课时，未配置时回退班级主课程。 | AC-04-07 |
| FR-04-07 | 入班原因：`reason` 取 1 报名 / 2 补课 / 3 试听 / 4 转班；补课与试听不占容量，报名与转班占容量。该字段是我们相对参考系统新增的口径（参考系统靠「报读课程」筛人、不记原因），保留理由是补课/试听不占容量与退班统计需要。 | AC-04-08 |
| FR-04-08 | 不做主班标识：一个学员可同时在多个班；班级只表达归属，扣课以课次学员的实际消费课程为准（D-28）。 | AC-04-09 |
| FR-04-10 | 多课程班（D-30）：一个班可关联多门课程，`edu_class_course` 保存 `(class_id, course_id)` 与可选的每次扣课数；`edu_class.course_id` 降为主课程，仅用于列表默认展示与排课默认值，不参与扣课判定。 | AC-04-11 |
| FR-04-09 | 班级教学参数 8 项按「班级非 0 值覆盖课程默认值」取值：`deduct_lessons`、`teach_lessons`、`lesson_minutes`、`min_open_students`、`leave_deduct_mode`、`absent_deduct`、`allow_online_select`（语义：该班是否允许被约/被选，D-33）、`capacity_overflow`（D-29）；保存时校验范围，`lesson_minutes` 取 30–300、`min_open_students` 取 0–500、`leave_deduct_mode` 取 0/1/2。 | AC-04-10 |

## 4. 字段清单

### TBL-07 `edu_class`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `course_id` | `bigint` | NO | `NULL` | 主课程编号；仅列表默认展示与排课默认值，多课程见 edu_class_course（D-30） |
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
| `status` | `tinyint` | NO | `1` | 状态：1在读 2已转班 3已退班 |

### TBL-26 `edu_class_course`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 该班该课程的每次扣课数；0 = 取课程 dec_lessons |
| `is_primary` | `bit(1)` | NO | `b'0'` | 是否主课程：仅用于列表默认展示，不影响扣课 |
| `sort` | `int` | NO | `0` | 排序 |

## 5. 流程

```mermaid
flowchart LR
  A[建班 0 招生中] --> B[分班]
  B --> C[开班 1 开课中]
  C --> D[排课 05]
  C --> E[转班]
  C --> F[退班]
  C --> G[结课 2]
  A --> H[取消 3]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-04-01 | 容量填 0 或 501 保存返回 `EDU_PARAM_ERROR`。 |
| AC-04-02 | 第 21 个学员分入容量 20 的班级返回 `CLASS_FULL` 1_003_005_002。 |
| AC-04-03 | 同一学员重复分入同一班级返回 `CLASS_STUDENT_DUPLICATE` 1_003_005_001。 |
| AC-04-04 | 转班成功后，A 班人数减 1、B 班人数加 1，学员历史点名记录仍指向 A 班课次。 |
| AC-04-05 | 退班后该学员不再出现在点名名单，历史课消流水不变。 |
| AC-04-06 | 对已结课班级排课返回 `CLASS_STATUS_INVALID` 1_003_005_004。 |
| AC-04-07 | 给未买课的学员分班可以成功；点名时按该行 `consume_course_id` 扣该课程账户，未配置时扣班级主课程账户。 |
| AC-04-08 | `reason=2 补课` 的学员入满员班成功（不占容量）；`reason=1 报名` 入满员班返回 `CLASS_FULL` 1_003_005_002。 |
| AC-04-11 | 给一个班关联数学与语文两门课成功；排课计划可选两门课中的任意一门；点名时按学员该行 `consume_course_id` 分别扣两门课的账户；重复关联同一课程返回 `CLASS_COURSE_DUPLICATE` 1_003_005_005。 |
| AC-04-09 | 不做主班：同一学员可同时在多个班，入班不校验同课程唯一性；班级列表无主班标识，学员详情按班级逐条展示（D-28）。 |
| AC-04-10 | 班级 `deduct_lessons=0` 时点名按课程 `dec_lessons` 扣课；填 2 时同一课次扣 2 课时；`leave_deduct_mode` 填 3 保存返回 `EDU_PARAM_ERROR` 1_003_000_000。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- v4.1 修正 4：撤销「订单-分班强制关联」，补 `consume_course_id` 与 `reason` 两列；不做主班标识（D-28；`OP-06` 已关闭）。
- `OP-02`：已关闭：ALTA-16（Stage 3 只读调研）已点过班级与约课页面，结论已回填，不再单独开票（负责人：已定）
- `OP-03`：已关闭：私教形态由 Mika 2026-11-30 定案（不进班级、1v2/1v3、按老师级别定价、按次扣）（负责人：已定）
