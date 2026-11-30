# 10 课时对账 · 需求（PRD）

## 1. 业务目标

按月生成对账批次，冻结当期账户余额快照。

## 2. 范围

- 按月生成对账批次，冻结当期账户余额快照。
- 快照：`(tenant_id, period, student_course_id)` 唯一，记录期初、本期增减、期末。
- 差异：快照期末与账户当前余额不一致则 `RECONCILE_HAS_DIFF`，禁止确认。
- 锁定与确认：锁定后不可重算，确认后归档。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-10-01 | 生成对账批次：按期间 `yyyy-MM` 生成，租户内唯一；重复生成返回既有批次。 | AC-10-01 |
| FR-10-02 | 快照计算：期初 = 上期期末；本期增减 = 期间内流水合计；期末 = 期初 + 增减。 | AC-10-02 |
| FR-10-03 | 差异检测：期末与账户当前余额不一致的账户列入差异清单，存在差异时确认返回 `RECONCILE_HAS_DIFF`。 | AC-10-03 |
| FR-10-04 | 锁定：锁定后批次不可重算，重算返回 `RECONCILE_LOCKED`。 | AC-10-04 |
| FR-10-05 | 确认：无差异且已锁定的批次可确认，确认后归档并记录确认人与时间。 | AC-10-05 |
| FR-10-06 | 导出：对账明细导出 Excel，超过 2000 行返回 `EXPORT_ROWS_EXCEED`。 | AC-10-06 |

## 4. 字段清单

### TBL-22 `edu_reconcile_batch`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `period` | `char(7)` | NO | `NULL` | 月份 yyyy-MM |
| `status` | `tinyint` | NO | `0` | 状态：0已生成 1已确认 2已锁定 |
| `account_count` | `int` | NO | `0` | 账户数 |
| `diff_count` | `int` | NO | `0` | 差异账户数 |
| `balance_lessons` | `decimal(12,1)` | NO | `0.0` | 期末余额合计 |
| `generated_time` | `datetime` | YES | `NULL` | 生成时间 |
| `confirmed_by` | `bigint` | YES | `NULL` | 确认人 |
| `confirmed_time` | `datetime` | YES | `NULL` | 确认时间 |

### TBL-23 `edu_reconcile_snapshot`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `period` | `char(7)` | NO | `NULL` | 月份 yyyy-MM |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `student_course_id` | `bigint` | NO | `NULL` | 课时账户编号 |
| `begin_lessons` | `decimal(8,1)` | NO | `0.0` | 期初课时 |
| `end_lessons` | `decimal(8,1)` | NO | `0.0` | 期末课时 |
| `purchased` | `decimal(8,1)` | NO | `0.0` | 当月购买 |
| `gifted` | `decimal(8,1)` | NO | `0.0` | 当月赠送 |
| `consumed` | `decimal(8,1)` | NO | `0.0` | 当月消耗 |
| `refunded` | `decimal(8,1)` | NO | `0.0` | 当月退费 |
| `expired` | `decimal(8,1)` | NO | `0.0` | 当月过期 |
| `diff_lessons` | `decimal(8,1)` | NO | `0.0` | 差额 |

## 5. 流程

```mermaid
flowchart LR
  A[生成批次 0 草稿] --> B[计算快照]
  B --> C{有差异?}
  C -- 有 --> D[差异清单 → 修正后重算]
  C -- 无 --> E[锁定 1]
  E --> F[确认 2 已确认]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-10-01 | 同期间重复生成返回同一批次 id，不新建。 |
| AC-10-02 | 构造期初 10、期间 +5/−3，期末为 12。 |
| AC-10-03 | 人为改动账户余额后确认对账返回 `RECONCILE_HAS_DIFF` 1_003_011_002。 |
| AC-10-04 | 锁定后重算返回 `RECONCILE_LOCKED` 1_003_011_001。 |
| AC-10-05 | 确认成功后批次状态为 `2 已确认`，再次确认返回 `RECONCILE_LOCKED`。 |
| AC-10-06 | 导出 2001 行明细返回 `EXPORT_ROWS_EXCEED`。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 快照批量写入，`reconcile-batch-size` 默认 500。
