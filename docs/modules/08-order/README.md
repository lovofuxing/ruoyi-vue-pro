# 08 订单·收款·退费（order）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 订单：开单、明细、整单折扣、作废、导出；一个订单可含多门课程。
- 收款：按订单多次收款，支持部分收款；收款后按 `order.auto-create-account` 自动建账户与批次。
- 退费：90 天窗口（`refund.max-days`）、实收基数、按课时折算；审批开关 `refund.need-approve`（默认关闭，D-13）。
- 售卖形态互斥范围 = 同一账户内不能混（v4.1 修正 5 / D-17）：同一门课的不同老师、不同形态可各自建账户。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30121 | 订单管理 | `/finance/order` | `edu:order:query`（PERM-011） |
| 30122 | 收款管理 | `/finance/payment` | `edu:payment:query`（PERM-012） |
| 30123 | 退费管理 | `/finance/refund` | `edu:refund:query`（PERM-013） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-051 | `edu:order:create` | 订单管理新增 |
| PERM-054 | `edu:order:update` | 订单管理修改 |
| PERM-052 | `edu:order:delete` | 订单管理删除 |
| PERM-053 | `edu:order:export` | 订单管理导出 |
| PERM-055 | `edu:payment:create` | 收款管理新增 |
| PERM-058 | `edu:refund:create` | 退费管理新增 |
| PERM-057 | `edu:refund:confirm` | 退费管理确认 |
| PERM-056 | `edu:refund:cancel` | 退费管理取消 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-082 | POST | `/admin-api/edu/order/create` | `edu:order:create` | 订单新增 |
| API-083 | PUT | `/admin-api/edu/order/update` | `edu:order:update` | 仅待收款/部分收款可改 |
| API-084 | DELETE | `/admin-api/edu/order/delete?id=` | `edu:order:delete` | 仅待收款未收款 |
| API-085 | GET | `/admin-api/edu/order/get?id=` | `edu:order:query` | 订单查询详情 |
| API-086 | GET | `/admin-api/edu/order/page` | `edu:order:query` | 订单分页查询 |
| API-087 | PUT | `/admin-api/edu/order/cancel?id=` | `edu:order:update` | 订单取消 |
| API-088 | GET | `/admin-api/edu/order/export` | `edu:order:export` | 订单导出 |
| API-089 | POST | `/admin-api/edu/order/calculate` | `edu:order:query` | 试算应收 |
| API-090 | POST | `/admin-api/edu/payment/create` | `edu:payment:create` | 收款新增 |
| API-091 | GET | `/admin-api/edu/payment/page` | `edu:payment:query` | 收款分页查询 |
| API-092 | GET | `/admin-api/edu/payment/list-by-order?orderId=` | `edu:payment:query` | 收款按订单列表 |
| API-093 | GET | `/admin-api/edu/payment/get?id=` | `edu:payment:query` | 收款查询详情 |
| API-094 | POST | `/admin-api/edu/refund/create` | `edu:refund:create` | 退费新增 |
| API-095 | POST | `/admin-api/edu/refund/preview` | `edu:refund:query` | 试算可退金额 |
| API-096 | PUT | `/admin-api/edu/refund/confirm?id=` | `edu:refund:confirm` | 退费确认 |
| API-097 | PUT | `/admin-api/edu/refund/cancel?id=` | `edu:refund:cancel` | 退费取消 |
| API-098 | GET | `/admin-api/edu/refund/page` | `edu:refund:query` | 退费分页查询 |
| API-099 | GET | `/admin-api/edu/refund/get?id=` | `edu:refund:query` | 退费查询详情 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-12 | `edu_order` | 订单 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-13 | `edu_order_item` | 订单明细 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-14 | `edu_payment` | 收款记录 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-15 | `edu_refund` | 退费单 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：02 学员、03 课程与价目、04 班级。下游：09 账户（收款后建批次）、10 对账（收款与退费进对账）。

## 6. 说明

- 退费审批走配置项而非 BPM（D-13），权限复用 `edu:refund:confirm`，不新增权限点。
- 订单状态机的合法迁移在 `EduOrderServiceImpl` 单点校验。
