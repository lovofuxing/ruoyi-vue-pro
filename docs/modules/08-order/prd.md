# 08 订单·收款·退费 · 需求（PRD）

## 1. 业务目标

订单：开单、明细、整单折扣、作废、导出；一个订单可含多门课程。

## 2. 范围

- 订单：开单、明细、整单折扣、作废、导出；一个订单可含多门课程。
- 收款：按订单多次收款，支持部分收款；收款后按 `order.auto-create-account` 自动建账户与批次。
- 退费：90 天窗口（`refund.max-days`）、实收基数、按课时折算；审批开关 `refund.need-approve`（默认关闭，D-13）。
- 售卖形态互斥范围 = 同一账户内不能混（v4.1 修正 5 / D-17）：同一门课的不同老师、不同形态可各自建账户。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-08-01 | 开单：选学员、加明细（课程 + 价目 + 数量 + 折扣），应收 = 明细合计 − 整单折扣；金额一律 `decimal(12,2)`。 | AC-08-01 |
| FR-08-02 | 售卖形态互斥：明细中同一账户（学员 + 课程 + 老师）出现两种 `sale_mode`，或与该账户已有形态不一致，返回 `COURSE_SALE_MODE_MISMATCH`；不同老师各自建账户，互不影响。 | AC-08-02、AC-08-03 |
| FR-08-03 | 收款：单笔收款 ≤ 应收 − 已收，超出返回 `PAYMENT_AMOUNT_EXCEED`；支持多次部分收款直到收满。 | AC-08-04 |
| FR-08-04 | 自动建账：收款成功后按明细建账户与批次，一次报名 = 一条入账批次（M5）。 | AC-08-05 |
| FR-08-05 | 退费：申请金额 ≤ min(可退课时 × 实付单价, 实收 − 已退)；超过 90 天返回 `EDU_PARAM_ERROR` 提示超出退费窗口。 | AC-08-06、AC-08-07 |
| FR-08-06 | 退费审批：`refund.need-approve=false` 时退费单直接 `1 已退款`；为 `true` 时先 `0 待确认`，由 `edu:refund:confirm` 二次确认后才写负向流水。 | AC-08-08 |
| FR-08-07 | 退费执行：写账户退费流水（`type=5`），账户与批次同步扣减 `remaining_lessons`，订单状态转 `3 部分退费 / 4 已退费`。 | AC-08-09 |
| FR-08-08 | 订单作废：仅未收款订单可作废，已收款订单走退费。 | AC-08-10 |

## 4. 字段清单

### TBL-12 `edu_order`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `order_no` | `varchar(32)` | NO | `NULL` | 订单号，租户内唯一 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `type` | `tinyint` | NO | `1` | 类型：1新报 2续费 3办卡 4物品 5费用 |
| `source` | `tinyint` | NO | `1` | 来源：1前台 2导入 3其他 |
| `status` | `tinyint` | NO | `0` | 状态：0待收款 1部分收款 2已收款 3部分退费 4已退费 5已取消 |
| `total_amount` | `decimal(12,2)` | NO | `0.00` | 明细合计 |
| `discount_amount` | `decimal(12,2)` | NO | `0.00` | 整单折扣 |
| `receivable_amount` | `decimal(12,2)` | NO | `0.00` | 应收金额 |
| `paid_amount` | `decimal(12,2)` | NO | `0.00` | 已收金额 |
| `refund_amount` | `decimal(12,2)` | NO | `0.00` | 已退金额 |
| `salesperson_id` | `bigint` | YES | `NULL` | 业绩归属人 |
| `deal_time` | `datetime` | NO | `NULL` | 成交时间 |
| `remark` | `varchar(500)` | YES | `NULL` | 对外备注 |
| `internal_remark` | `varchar(500)` | YES | `NULL` | 对内备注 |
| `attachments` | `varchar(2000)` | YES | `NULL` | 附件 JSON 数组 |
| `client_token` | `varchar(64)` | YES | `NULL` | 幂等键 |

### TBL-13 `edu_order_item`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `order_id` | `bigint` | NO | `NULL` | 订单编号 |
| `item_type` | `tinyint` | NO | `1` | 类型：1课程 2物品 3费用 4套餐 5储值卡 |
| `ref_id` | `bigint` | YES | `NULL` | 课程/物品编号 |
| `name` | `varchar(100)` | NO | `NULL` | 名称快照 |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 单价 |
| `quantity` | `decimal(10,2)` | NO | `0.00` | 数量（课程=课时数） |
| `gift_quantity` | `decimal(10,2)` | NO | `0.00` | 赠送数量 |
| `discount_amount` | `decimal(12,2)` | NO | `0.00` | 明细折扣 |
| `amount` | `decimal(12,2)` | NO | `0.00` | 金额=单价×数量−折扣 |
| `deduct_mode` | `tinyint` | YES | `NULL` | 扣课方式快照 |
| `valid_from` | `date` | YES | `NULL` | 有效期起 |
| `valid_to` | `date` | YES | `NULL` | 有效期止 |
| `snapshot` | `varchar(1000)` | YES | `NULL` | 商品快照 JSON |
| `price_id` | `bigint` | YES | `NULL` | 课程标准收费编号（价目快照来源） |
| `sale_mode` | `tinyint` | YES | `NULL` | 售卖形态快照：1课时包 2周期班 3一对一 |

### TBL-14 `edu_payment`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `payment_no` | `varchar(32)` | NO | `NULL` | 收款单号 |
| `order_id` | `bigint` | NO | `NULL` | 订单编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `amount` | `decimal(12,2)` | NO | `NULL` | 收款金额 |
| `method` | `tinyint` | NO | `1` | 方式：1现金 2微信 3支付宝 4POS 5银行转账 6其他 |
| `paid_time` | `datetime` | NO | `NULL` | 到账时间 |
| `operator_id` | `bigint` | YES | `NULL` | 经办人 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2部分退款 3全额退款 |
| `transaction_no` | `varchar(64)` | YES | `NULL` | 外部流水号 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `client_token` | `varchar(64)` | YES | `NULL` | 幂等键 |

### TBL-15 `edu_refund`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `refund_no` | `varchar(32)` | NO | `NULL` | 退费单号 |
| `order_id` | `bigint` | NO | `NULL` | 订单编号 |
| `payment_id` | `bigint` | YES | `NULL` | 原收款编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `amount` | `decimal(12,2)` | NO | `NULL` | 退费金额 |
| `lessons` | `decimal(8,1)` | NO | `0.0` | 冲减课时 |
| `reason` | `varchar(500)` | NO | `NULL` | 退费原因 |
| `refund_time` | `datetime` | NO | `NULL` | 退费时间 |
| `operator_id` | `bigint` | YES | `NULL` | 经办人 |
| `status` | `tinyint` | NO | `1` | 状态：0待确认 1已退款 2已撤销 |
| `client_token` | `varchar(64)` | YES | `NULL` | 幂等键 |

## 5. 流程

```mermaid
flowchart LR
  A[开单] --> B{sale_mode 一致?}
  B -- 否 --> C[COURSE_SALE_MODE_MISMATCH]
  B -- 是 --> D[收款]
  D --> E[建账户+批次 09]
  D --> F{退费?}
  F -- 是 --> G[退费申请]
  G --> H{need-approve?}
  H -- false --> I[已退款 → 负向流水]
  H -- true --> J[待确认] --> I
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-08-01 | 两张明细各 1000 元、整单折扣 200，应收为 1800.00。 |
| AC-08-02 | 同一订单对同一账户（同课程同老师）先选课时包价目再选一对一价目，保存返回 `COURSE_SALE_MODE_MISMATCH` 1_003_008_003。 |
| AC-08-03 | 学员已有课时包账户，新开单为同一课程但换一位老师，可以成功并生成第二个账户；若同一位老师则返回 `COURSE_SALE_MODE_MISMATCH`。 |
| AC-08-04 | 应收 1000，收款 1200 返回 `PAYMENT_AMOUNT_EXCEED` 1_003_009_001。 |
| AC-08-05 | 收款 1000 后该学员该课程出现 1 条账户、1 条批次，账户余额 = 批次剩余。 |
| AC-08-06 | 退费申请 5000 而实收 3000，返回 `REFUND_AMOUNT_EXCEED` 1_003_009_002。 |
| AC-08-07 | 成交时间 91 天前的订单发起退费，返回 `EDU_PARAM_ERROR` 且提示超出 90 天窗口。 |
| AC-08-08 | `refund.need-approve=true` 时新建退费单状态为 0 待确认，未确认前账户余额不变。 |
| AC-08-09 | 确认退费后账户余额减少、`edu_lesson_consume` 新增 `type=5` 流水、订单 `refund_amount` 增加。 |
| AC-08-10 | 对已收款订单作废返回 `ORDER_STATUS_INVALID` 1_003_008_001。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 退费审批走配置项而非 BPM（D-13），权限复用 `edu:refund:confirm`，不新增权限点。
- 订单状态机的合法迁移在 `EduOrderServiceImpl` 单点校验。
