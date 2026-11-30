# 09 课时账户 · 需求（PRD）

## 1. 业务目标

账户：`(student_id, course_id, teacher_id)` 租户内唯一，余额 = 各批次剩余之和（M5 + v4.1 修正 3；班课 `teacher_id = 0`）。

## 2. 范围

- 账户：`(student_id, course_id, teacher_id)` 租户内唯一，余额 = 各批次剩余之和（M5 + v4.1 修正 3；班课 `teacher_id = 0`）。
- 批次：一次报名一条入账批次（购买 + 赠送），有效期按批次独立。
- 流水：购买、上课扣减、撤销、调整、赠送、退费、过期七类，`lessons` 有符号。
- 欠课时清单：`remaining_lessons < 0` 的账户，按剩余课时升序（FR-01）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-09-01 | 账户唯一：同一学员 + 同一课程 + 同一老师只有一条账户；班课按 `teacher_id = 0` 共用一条，私教课按老师各自建账；重复报名自动汇总到同一账户（R1）。 | AC-09-01 |
| FR-09-02 | 入账批次：每笔报名生成一条批次，批次有独立有效期与剩余课时；账户余额 = Σ 有效批次剩余。 | AC-09-02 |
| FR-09-03 | 扣课顺序（M6/D-04）：① 赠课批次按 `account.gift.deduct-last` 决定是否最后扣（默认 true）→ ② 到期日早的批次优先（空有效期视为永久、排最后）→ ③ 同到期日按入账先后。 | AC-09-03、AC-09-04 |
| FR-09-04 | 负课时：`attendance.allow-negative=true` 时余额可为负，首次转负写 `negative_since`，回正清空。 | AC-09-05 |
| FR-09-05 | 冻结/解冻：`status=5 冻结` 的账户不可扣课，扣课返回 `ACCOUNT_FROZEN`。 | AC-09-06 |
| FR-09-06 | 手工调整：`edu:account:adjust` 权限可加/减课时，必须填备注，写 `type=3` 流水。 | AC-09-07 |
| FR-09-07 | 过期：每日 01:00 由 `eduAccountExpireJob` 把到期批次剩余置 0 并写 `type=6` 流水（全系统只此一个过期任务）。 | AC-09-08 |
| FR-09-08 | 欠课时清单：`remaining_lessons < 0` 分页查询，按剩余课时升序；导出受 2000 行上限约束。 | AC-09-09 |

## 4. 字段清单

### TBL-16 `edu_student_course`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `teacher_id` | `bigint` | NO | `0` | 授课老师；0 = 班课共用账户，私教课按老师各自建账（v4.1 修正 3） |
| `sale_mode` | `tinyint` | NO | `1` | 售卖形态：1课时包 2周期班 3一对一 |
| `total_lessons` | `decimal(8,1)` | NO | `0.0` | 累计入账课时（含赠送） |
| `consumed_lessons` | `decimal(8,1)` | NO | `0.0` | 已消耗课时 |
| `refunded_lessons` | `decimal(8,1)` | NO | `0.0` | 退费作废课时 |
| `expired_lessons` | `decimal(8,1)` | NO | `0.0` | 过期作废课时 |
| `remaining_lessons` | `decimal(8,1)` | NO | `0.0` | 剩余课时（= 各有效批次剩余之和） |
| `negative_since` | `date` | YES | `NULL` | 首次转负日期，余额回正时清空（FR-01） |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 最近一次实付单价 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已耗尽 3已过期 4已退 5冻结 |
| `version` | `int` | NO | `0` | 乐观锁版本 |

### TBL-17 `edu_account_batch`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `account_id` | `bigint` | NO | `NULL` | 课时账户编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号（冗余） |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `order_id` | `bigint` | YES | `NULL` | 来源订单 |
| `order_item_id` | `bigint` | YES | `NULL` | 来源订单明细 |
| `batch_no` | `varchar(32)` | NO | `NULL` | 批次号，租户内唯一 |
| `source` | `tinyint` | NO | `1` | 来源：1报名 2赠送 3补差 4手工 |
| `purchased_lessons` | `decimal(8,1)` | NO | `0.0` | 购买课时 |
| `gift_lessons` | `decimal(8,1)` | NO | `0.0` | 赠送课时 |
| `consumed_lessons` | `decimal(8,1)` | NO | `0.0` | 已消耗课时 |
| `refunded_lessons` | `decimal(8,1)` | NO | `0.0` | 退费作废课时 |
| `expired_lessons` | `decimal(8,1)` | NO | `0.0` | 过期作废课时 |
| `remaining_lessons` | `decimal(8,1)` | NO | `0.0` | 剩余课时 |
| `valid_from` | `date` | YES | `NULL` | 有效期起 |
| `valid_to` | `date` | YES | `NULL` | 有效期止，空=永久 |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 实付单价 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已耗尽 3已过期 4已退 |
| `version` | `int` | NO | `0` | 乐观锁版本 |

### TBL-18 `edu_lesson_consume`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_course_id` | `bigint` | NO | `NULL` | 课时账户编号 |
| `batch_id` | `bigint` | NO | `0` | 入账批次编号（过期/调整类流水为 0） |
| `student_id` | `bigint` | NO | `NULL` | 学员编号（冗余） |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `class_id` | `bigint` | YES | `NULL` | 班级编号 |
| `lesson_id` | `bigint` | YES | `NULL` | 课次编号 |
| `attendance_id` | `bigint` | YES | `NULL` | 点名编号 |
| `type` | `tinyint` | NO | `NULL` | 类型：0购买 1上课扣减 2撤销 3调整 4赠送 5退费 6过期 |
| `lessons` | `decimal(8,1)` | NO | `NULL` | 变动课时，有符号：增为正、扣为负 |
| `before_lessons` | `decimal(8,1)` | NO | `NULL` | 变动前余额 |
| `after_lessons` | `decimal(8,1)` | NO | `NULL` | 变动后余额 |
| `occurred_time` | `datetime` | NO | `NULL` | 发生时间 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `revoke_of_id` | `bigint` | YES | `NULL` | 被撤销的原流水编号 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已撤销 |
| `active_attendance_id` | `bigint` | YES | `NULL` | 有效行点名ID：仅 status=1 时等于 attendance_id，用于部分唯一 |

## 5. 流程

```mermaid
flowchart LR
  A[收款 08] --> B{账户存在?}
  B -- 否 --> C[建账户]
  B -- 是 --> D[复用账户]
  C --> E[建批次]
  D --> E
  E --> F[点名扣课 06]
  F --> G[按批次顺序扣减 + 写流水]
  G --> H[余额可能为负 → 欠课时清单]
  E --> I[到期任务 → 过期流水]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-09-01 | 同一学员同一课程第二次报名收款后，账户数仍为 1，批次数为 2。 |
| AC-09-02 | 两批各 10 课时，账户 `remaining_lessons` 为 20；扣 3 课时后为 17。 |
| AC-09-03 | 批次 A 到期 2026-12-31（赠课 5）、批次 B 到期 2027-12-31（购买 10），默认配置扣 1 课时扣的是 B；把 `account.gift.deduct-last` 改为 false 后扣的是 A。 |
| AC-09-04 | 两批均非赠课、到期日不同，扣课先扣到期早的批次。 |
| AC-09-05 | 余额 0 的账户被点名出勤后余额 −1，`negative_since` 为当天日期；补入 1 课时后 `negative_since` 变 NULL。 |
| AC-09-06 | 冻结账户被点名扣课返回 `ACCOUNT_FROZEN` 1_003_010_002。 |
| AC-09-07 | 手工加 10 课时后写 `type=3`、`lessons=10` 流水，`before/after` 与余额一致。 |
| AC-09-08 | 把批次有效期改为昨天，跑过期任务后该批次剩余为 0，写 `type=6` 负向流水。 |
| AC-09-09 | 构造 3 个负余额账户，清单按剩余课时升序返回，分页 total 为 3。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- M5 是破坏性重构：旧表一订单一账户，新表 `(student_id, course_id, teacher_id)` 唯一 + 批次表（班课 `teacher_id=0`）；迁移方案见 `MIGRATION-NOTES.md`。
- 流水表 `edu_lesson_consume` 新增 `batch_id`，历史流水需按订单回填。
