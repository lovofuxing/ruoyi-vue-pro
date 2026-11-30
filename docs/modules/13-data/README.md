# 13 数据中心（data）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 经营汇总：在读学员数、本月新增、本月课消、本月收款、欠课时人数、今日课次。
- 财务数据（P1）：收款、退费、课消金额按月汇总，按课程/销售分组。
- 首页工作台复用本模块接口，卡片显隐由 `dashboard.show-finance` 按角色控制。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30131 | 经营汇总 | `/data/overview` | `edu:stat:query`（PERM-017） |
| 30132 | 财务数据 | `/data/finance-data` | `edu:stat:finance`（PERM-018） |


## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-126 | GET | `/admin-api/edu/stat/overview` | `edu:stat:query` | 统计总览 |
| API-127 | GET | `/admin-api/edu/stat/student-trend` | `edu:stat:query` | 统计学员趋势 |
| API-128 | GET | `/admin-api/edu/stat/lesson-consume` | `edu:stat:query` | 统计课消统计 |
| API-129 | GET | `/admin-api/edu/stat/order-amount` | `edu:stat:query` | 统计订单金额统计 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

本模块不新增数据表。

## 5. 依赖

上游：02/06/08/09 全部业务表（只读）。

## 6. 说明

- 本模块不新增表，全部为只读聚合；`edu:stat:finance` 是独立权限点，供财务看板使用。
