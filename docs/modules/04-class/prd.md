# 04 班级与分班 · 需求（PRD）

## 1. 业务目标

班级：课程、名称、班主任、教室、容量、计划起止日期、状态。

## 2. 范围

- 班级：课程、名称、班主任、教室、容量、计划起止日期、状态。
- 分班：学员加入/移出班级、容量校验、重复校验；转班、退班、结课。
- 分班与订单解耦（v4.1 修正 4）：入班只表达「谁在这个班上这门课」，不校验是否买过、买了多少。
- `edu_class_student` 增 `consume_course_id`（默认消费课程，点名按它扣课）与 `reason`（报名/补课/试听/转班）。
- 主班标识仍只出方案（OP-06）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-04-01 | 班级新增/编辑：课程必填且启用；容量 1–500，默认取 `class.default-capacity`（20）。 | AC-04-01 |
| FR-04-02 | 分班：入班必须指定 `consume_course_id`（默认消费课程）与 `reason`；容量已满返回 `CLASS_FULL`，重复分班返回 `CLASS_STUDENT_DUPLICATE`。 | AC-04-02、AC-04-03 |
| FR-04-03 | 转班：从 A 班移到 B 班，原记录置为已转出，新记录写入目标班，两步在同一事务。 | AC-04-04 |
| FR-04-04 | 退班：学员退出班级，历史点名与课消不变。 | AC-04-05 |
| FR-04-05 | 结课：班级 `1 开课中 → 2 已结课`，结课后不可排新课次。 | AC-04-06 |
| FR-04-06 | 分班与订单解耦（v4.1 修正 4）：分班不校验订单、不要求先买后分；点名按该行 `consume_course_id` 决定扣哪门课的课时，未配置时回退班级主课程。 | AC-04-07 |
| FR-04-07 | 入班原因：`reason` 取 1 报名 / 2 补课 / 3 试听 / 4 转班；补课与试听不占容量，报名与转班占容量。 | AC-04-08 |
| FR-04-08 | 主班标识（只出方案，待 OP-06）：一个学员同一课程只允许一个主班，需新增 `edu_class_student.is_primary`；本轮不改表。 | AC-04-09 |

## 4. 字段清单

### TBL-07 `edu_class`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `name` | `varchar(100)` | NO | `NULL` | 班级名称 |
| `teacher_id` | `bigint` | YES | `NULL` | 班主任/授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `capacity` | `int` | NO | `20` | 容量 |
| `planned_start_date` | `date` | YES | `NULL` | 计划开班日期 |
| `planned_end_date` | `date` | YES | `NULL` | 计划结班日期 |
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
| AC-04-09 | 方案验收：文档给出「同一课程一个主班」的唯一性判定与冲突提示文案，本轮不含 DDL 变更。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- v4.1 修正 4：撤销「订单-分班强制关联」，补 `consume_course_id` 与 `reason` 两列；主班标识只出方案，待 OP-06 拍板。
- `OP-02`：是否开一张只读调研票去参考系统点一遍班级与分班页面（`#/educational/classMgr`、`#/educational/reservationMgr`）（负责人：Jonny）
- `OP-03`：私教课六问的最终形态（专题已给推荐）（负责人：Jonny）
