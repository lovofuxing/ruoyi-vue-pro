# 03 课程与收费 · 需求（PRD）

## 1. 业务目标

课程：名称、编码、班型（`class_type`）、售卖形态（`sale_mode`）、扣课方式、标准课时、单次时长、标准单价、有效期、状态。

## 2. 范围

- 课程：名称、编码、班型（`class_type`）、售卖形态（`sale_mode`）、扣课方式、标准课时、单次时长、标准单价、有效期、状态。
- 收费标准：一门课可有多条价目（课时包 / 周期班 / 一对一），开单时选标准，改价留痕（`edu_course_price`）。
- 售卖形态互斥：同一账户（学员 + 课程 + 老师）内只允许一种 `sale_mode`，不同老师各自建账户（M7 + v4.1 修正 5 / D-17）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-03-01 | 课程新增/编辑/停用：编码租户内唯一，停用后不可开单但历史班级与订单不受影响。 | AC-03-01、AC-03-02 |
| FR-03-02 | 班型 `class_type`：`1 一对一`、`2 一对多（班课）`（M4，语义变更后取值含义以本节为准）。 | AC-03-03 |
| FR-03-03 | 售卖形态 `sale_mode`：`1 课时包`、`2 周期班`、`3 一对一`；开单时课程形态与所选价目形态必须一致。 | AC-03-04 |
| FR-03-04 | 扣课方式 `deduct_mode`：`1 按课时`、`2 按天`；按天课程的点名只记录出勤不扣课时。 | AC-03-05 |
| FR-03-05 | 收费标准：同一课程下价目名称唯一；`total_lessons`、`gift_lessons`、`price`、`valid_days` 必填；停用价目不影响已开订单。 | AC-03-06、AC-03-07 |
| FR-03-06 | 改价留痕：价目修改写 `edu_course_price` 的 `updater`/`update_time`，订单明细保存价目快照（`edu_order_item.snapshot`）。 | AC-03-08 |
| FR-03-07 | 删除课程：被班级或订单引用时返回 `COURSE_REFERENCED`，只能停用。 | AC-03-09 |

## 4. 字段清单

### TBL-05 `edu_course`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | 课程名称 |
| `code` | `varchar(50)` | YES | `NULL` | 课程编码，租户内唯一 |
| `class_type` | `tinyint` | NO | `2` | 班型：1一对一 2班课 |
| `deduct_mode` | `tinyint` | NO | `1` | 扣课方式：1按课时 2按天 |
| `total_lessons` | `decimal(6,1)` | NO | `0.0` | 标准总课时（历史字段，扣课以课次 dec_count 为准） |
| `lesson_minutes` | `int` | NO | `45` | 单次课时长（分钟） |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 课时单价 |
| `valid_days` | `int` | NO | `0` | 有效期天数，0=永久 |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `sort` | `int` | NO | `0` | 排序 |
| `description` | `varchar(500)` | YES | `NULL` | 课程说明 |
| `max_students` | `int` | NO | `0` | 人数上限：私教 1/2/3；0 = 按班级容量 |
| `dec_lessons` | `decimal(4,1)` | NO | `1.0` | 默认每次扣课时数 |

### TBL-06 `edu_course_price`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `name` | `varchar(100)` | NO | `NULL` | 价目名称，同课程内唯一 |
| `price_type` | `tinyint` | NO | `1` | 价格类型：1课时包 2周期班 3一对一 |
| `total_lessons` | `decimal(6,1)` | NO | `0.0` | 总课时（课时包/一对一） |
| `gift_lessons` | `decimal(6,1)` | NO | `0.0` | 赠送课时 |
| `price` | `decimal(12,2)` | NO | `0.00` | 标准售价 |
| `valid_days` | `int` | NO | `0` | 有效期天数，0=永久 |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `sort` | `int` | NO | `0` | 排序 |
| `description` | `varchar(500)` | YES | `NULL` | 说明 |

## 5. 流程

```mermaid
flowchart LR
  A[建课程] --> B[建收费标准 1..n]
  B --> C[建班级 04]
  B --> D[开单 08 选价目]
  D --> E{学员同课程已有账户?}
  E -- 无 --> F[建账户 09]
  E -- 有且形态一致 --> G[追加批次 09]
  E -- 有且形态不同 --> H[拒绝 COURSE_SALE_MODE_MISMATCH]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-03-01 | 新增课程编码重复返回 `COURSE_CODE_DUPLICATE` 1_003_004_001。 |
| AC-03-02 | 停用课程后开单返回 `COURSE_DISABLED` 1_003_004_002。 |
| AC-03-03 | 课程列表按 `class_type=1` 筛选，只返回一对一课程，班课不出现。 |
| AC-03-04 | 课时包课程选择「一对一」价目开单返回 `COURSE_SALE_MODE_MISMATCH` 1_003_008_003。 |
| AC-03-05 | 按天课程的课次点名后，学员账户 `remaining_lessons` 不变，`edu_lesson_consume` 不新增扣减流水。 |
| AC-03-06 | 同一课程下新增同名价目返回 `COURSE_PRICE_NOT_EXISTS` 之外的唯一键冲突提示（统一转 `EDU_PARAM_ERROR`，提示「价目名称已存在」）。 |
| AC-03-07 | 停用价目后，历史订单详情仍能看到该价目名称与金额。 |
| AC-03-08 | 改价后新开订单的明细金额用新价，旧订单金额不变。 |
| AC-03-09 | 删除已被班级引用的课程返回 `COURSE_REFERENCED` 1_003_004_003。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- `class_type` 语义由「1一对一 2班课」改为「1 一对一 / 2 一对多（班课）」，取值不变、含义以 M4 为准。
- 收费标准是新增表（M2），旧设计只有课程上的单一单价。
