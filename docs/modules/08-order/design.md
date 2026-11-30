# 08 订单·收款·退费 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-15 `edu_order`

- 说明：订单
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`OrderDO extends TenantBaseDO`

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
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_order_no` | `tenant_id`, `order_no` |
| 唯一 | `uk_tenant_client_token` | `tenant_id`, `client_token` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |
| 普通 | `idx_tenant_status_time` | `tenant_id`, `status`, `deal_time` |

### TBL-16 `edu_order_item`

- 说明：订单明细
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`OrderItemDO extends TenantBaseDO`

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
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |
| `price_id` | `bigint` | YES | `NULL` | 课程标准收费编号（价目快照来源） |
| `sale_mode` | `tinyint` | YES | `NULL` | 售卖形态快照：1课时包 2周期班 3一对一 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_order` | `tenant_id`, `order_id` |
| 普通 | `idx_tenant_price` | `tenant_id`, `price_id` |

### TBL-17 `edu_payment`

- 说明：收款记录
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`PaymentDO extends TenantBaseDO`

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
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_payment_no` | `tenant_id`, `payment_no` |
| 唯一 | `uk_tenant_client_token` | `tenant_id`, `client_token` |
| 普通 | `idx_tenant_order` | `tenant_id`, `order_id` |
| 普通 | `idx_tenant_paid_time` | `tenant_id`, `paid_time` |

### TBL-18 `edu_refund`

- 说明：退费单
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`RefundDO extends TenantBaseDO`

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
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_refund_no` | `tenant_id`, `refund_no` |
| 唯一 | `uk_tenant_client_token` | `tenant_id`, `client_token` |
| 普通 | `idx_tenant_order` | `tenant_id`, `order_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-088 | POST | `/admin-api/edu/order/create` | `edu:order:create` | EduOrderSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | 订单新增 |
| API-089 | PUT | `/admin-api/edu/order/update` | `edu:order:update` | EduOrderSaveReqVO | Boolean | `ORDER_NOT_EXISTS` 1_003_008_000 | 仅待收款/部分收款可改 |
| API-090 | DELETE | `/admin-api/edu/order/delete?id=` | `edu:order:delete` | id: Long | Boolean | `ORDER_NOT_EXISTS` 1_003_008_000 | 仅待收款未收款 |
| API-091 | GET | `/admin-api/edu/order/get?id=` | `edu:order:query` | id: Long | EduOrderRespVO | `ORDER_NOT_EXISTS` 1_003_008_000 | 订单查询详情 |
| API-092 | GET | `/admin-api/edu/order/page` | `edu:order:query` | EduOrderPageReqVO | PageResult<EduOrderRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 订单分页查询 |
| API-093 | PUT | `/admin-api/edu/order/cancel?id=` | `edu:order:update` | id: Long | Boolean | `ORDER_NOT_EXISTS` 1_003_008_000；`EDU_PARAM_ERROR` 1_003_000_000 | 订单取消 |
| API-094 | GET | `/admin-api/edu/order/export` | `edu:order:export` | EduOrderPageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | 订单导出 |
| API-095 | POST | `/admin-api/edu/order/calculate` | `edu:order:query` | EduOrderCalculateReqVO | EduOrderCalculateRespVO | `ORDER_NOT_EXISTS` 1_003_008_000；`EDU_PARAM_ERROR` 1_003_000_000 | 试算应收 |
| API-096 | POST | `/admin-api/edu/payment/create` | `edu:payment:create` | EduPaymentSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | 收款新增 |
| API-097 | GET | `/admin-api/edu/payment/page` | `edu:payment:query` | EduPaymentPageReqVO | PageResult<EduPaymentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 收款分页查询 |
| API-098 | GET | `/admin-api/edu/payment/list-by-order?orderId=` | `edu:payment:query` | orderId: Long | List<EduPaymentRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 收款按订单列表 |
| API-099 | GET | `/admin-api/edu/payment/get?id=` | `edu:payment:query` | id: Long | EduPaymentRespVO | `PAYMENT_NOT_EXISTS` 1_003_009_000 | 收款查询详情 |
| API-100 | POST | `/admin-api/edu/refund/create` | `edu:refund:create` | EduRefundSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | 退费新增 |
| API-101 | POST | `/admin-api/edu/refund/preview` | `edu:refund:query` | EduRefundPreviewReqVO | EduRefundPreviewRespVO | `ORDER_NOT_EXISTS` 1_003_008_000；`REFUND_LESSON_EXCEED` 1_003_009_003；`EDU_PARAM_ERROR` 1_003_000_000 | 试算可退金额 |
| API-102 | PUT | `/admin-api/edu/refund/confirm?id=` | `edu:refund:confirm` | id: Long | Boolean | `REFUND_NOT_EXISTS` 1_003_009_004；`EDU_PARAM_ERROR` 1_003_000_000 | 退费确认 |
| API-103 | PUT | `/admin-api/edu/refund/cancel?id=` | `edu:refund:cancel` | id: Long | Boolean | `REFUND_NOT_EXISTS` 1_003_009_004；`EDU_PARAM_ERROR` 1_003_000_000 | 退费取消 |
| API-104 | GET | `/admin-api/edu/refund/page` | `edu:refund:query` | EduRefundPageReqVO | PageResult<EduRefundRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 退费分页查询 |
| API-105 | GET | `/admin-api/edu/refund/get?id=` | `edu:refund:query` | id: Long | EduRefundRespVO | `REFUND_NOT_EXISTS` 1_003_009_004 | 退费查询详情 |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 订单 `edu_order.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 待收款 | 1 / 2 / 5 | 部分收款 / 全额收款 / 作废 |
| 1 | 部分收款 | 2 / 3 / 5 | 收满 / 部分退费 / 作废 |
| 2 | 已收款 | 3 / 4 | 部分退费 / 全额退费 |
| 3 | 部分退费 | 4 | 继续退费 |
| 4 | 已退费 | — | 终态 |
| 5 | 已取消 | — | 终态 |

### 3.2 退费单 `edu_refund.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 待确认 | 1 / 3 | 确认退款 / 驳回 |
| 1 | 已退款 | — | 终态 |
| 3 | 已驳回 | — | 终态 |

`refund.need-approve=false` 时跳过 `0`，创建即 `1 已退款`。

## 4. 与其他模块的约束

- 退费审批走配置项而非 BPM（D-13），权限复用 `edu:refund:confirm`，不新增权限点。
- 订单状态机的合法迁移在 `EduOrderServiceImpl` 单点校验。
