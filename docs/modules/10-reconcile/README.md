# 10 课时对账（reconcile）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 按月生成对账批次，冻结当期账户余额快照。
- 快照：`(tenant_id, period, student_course_id)` 唯一，记录期初、本期增减、期末。
- 差异：快照期末与账户当前余额不一致则 `RECONCILE_HAS_DIFF`，禁止确认。
- 锁定与确认：锁定后不可重算，确认后归档。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30125 | 课时对账 | `/finance/reconcile` | `edu:reconcile:query`（PERM-018） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-074 | `edu:reconcile:generate` | 课时对账生成 |
| PERM-072 | `edu:reconcile:confirm` | 课时对账确认 |
| PERM-075 | `edu:reconcile:lock` | 课时对账锁定 |
| PERM-073 | `edu:reconcile:export` | 课时对账导出 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-119 | POST | `/admin-api/edu/reconcile/generate` | `edu:reconcile:generate` | 生成批次（按月，幂等：已有同 period 批次直接返回） |
| API-120 | GET | `/admin-api/edu/reconcile/page` | `edu:reconcile:query` | 对账分页查询 |
| API-121 | GET | `/admin-api/edu/reconcile/get?period=` | `edu:reconcile:query` | 对账查询详情 |
| API-122 | GET | `/admin-api/edu/reconcile/snapshot-page?period=` | `edu:reconcile:query` | 对账snapshot-page |
| API-123 | PUT | `/admin-api/edu/reconcile/confirm?period=` | `edu:reconcile:confirm` | 对账确认 |
| API-124 | PUT | `/admin-api/edu/reconcile/lock?period=` | `edu:reconcile:lock` | 对账锁定 |
| API-125 | GET | `/admin-api/edu/reconcile/export?period=` | `edu:reconcile:export` | 对账导出 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-22 | `edu_reconcile_batch` | 对账批次 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-23 | `edu_reconcile_snapshot` | 对账快照 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：09 账户与流水。下游：数据中心（财务数据）。

## 6. 说明

- 快照批量写入，`reconcile-batch-size` 默认 500。
