# 01 销售线索（lead）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 线索录入、分配、领取、移入/移出公有池、回收（线索 = `edu_student` 中 `status = 1 潜在` 的记录，见 D-01）。
- 跟进记录与跟进任务：新增跟进、下一跟进时间、逾期任务列表。
- 试听：预约、结果登记、过期、转报名（转报名调用 08 订单模块开单）。
- 预警：未跟进、流失风险、欠费提醒（P1，本轮只定义菜单与权限点）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30101 | 线索管理 | `/sale/lead` | `edu:student:pool:query`（PERM-001） |
| 30102 | 跟进管理 | `/sale/follow-up` | `edu:follow-up:query`（PERM-002） |
| 30103 | 试听记录 | `/sale/trial` | `edu:trial:query`（PERM-003） |
| 30104 | 预警提醒 | `/sale/warning` | `edu:warning:query`（PERM-004） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-020 | `edu:student:assign` | 线索管理分配 |
| PERM-021 | `edu:student:claim` | 线索管理领取 |
| PERM-022 | `edu:follow-up:create` | 跟进管理新增 |
| PERM-024 | `edu:follow-up:update` | 跟进管理修改 |
| PERM-023 | `edu:follow-up:delete` | 跟进管理删除 |
| PERM-025 | `edu:trial:create` | 试听记录新增 |
| PERM-027 | `edu:trial:update` | 试听记录修改 |
| PERM-026 | `edu:trial:delete` | 试听记录删除 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-001 | PUT | `/admin-api/edu/student/assign` | `edu:student:assign` | 分配跟进人 |
| API-002 | PUT | `/admin-api/edu/student/transfer-pool` | `edu:student:assign` | 移入公有池 |
| API-003 | PUT | `/admin-api/edu/student/claim` | `edu:student:claim` | 领取 |
| API-004 | GET | `/admin-api/edu/student/pool-page` | `edu:student:pool:query` | 公有池分页 |
| API-005 | POST | `/admin-api/edu/follow-up/create` | `edu:follow-up:create` | 跟进新增 |
| API-006 | PUT | `/admin-api/edu/follow-up/update` | `edu:follow-up:update` | 跟进修改 |
| API-007 | DELETE | `/admin-api/edu/follow-up/delete?id=` | `edu:follow-up:delete` | 跟进删除 |
| API-008 | GET | `/admin-api/edu/follow-up/get?id=` | `edu:follow-up:query` | 跟进查询详情 |
| API-009 | GET | `/admin-api/edu/follow-up/page` | `edu:follow-up:query` | 跟进分页查询 |
| API-010 | GET | `/admin-api/edu/follow-up/timeline?studentId=` | `edu:follow-up:query` | 跟进时间线 |
| API-011 | PUT | `/admin-api/edu/follow-up/finish?id=` | `edu:follow-up:update` | 跟进完成 |
| API-012 | GET | `/admin-api/edu/follow-up/todo-page` | `edu:follow-up:query` | 跟进待办分页 |
| API-013 | POST | `/admin-api/edu/trial/create` | `edu:trial:create` | 试听新增 |
| API-014 | PUT | `/admin-api/edu/trial/update` | `edu:trial:update` | 试听修改 |
| API-015 | DELETE | `/admin-api/edu/trial/delete?id=` | `edu:trial:delete` | 试听删除 |
| API-016 | GET | `/admin-api/edu/trial/page` | `edu:trial:query` | 试听分页查询 |
| API-017 | PUT | `/admin-api/edu/trial/finish?id=` | `edu:trial:update` | 试听完成 |
| API-018 | PUT | `/admin-api/edu/trial/cancel?id=` | `edu:trial:update` | 试听取消 |
| API-019 | POST | `/admin-api/edu/trial/convert` | `edu:trial:update` | 试听转报名 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-01 | `edu_follow_up` | 跟进记录 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-02 | `edu_trial` | 试听记录 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：02 学员（线索落 `edu_student`）、03 课程（试听课程）、07 老师（试听老师）。下游：08 订单（试听转报名）。

## 6. 说明

- 线索与学员同表（D-01）；学员编号已定（D-19 / OP-01 关闭）：不设业务编号，对外显示姓名 + 手机号后 4 位。
- 本模块不建自己的学员表，只读写 `edu_student` / `edu_student_guardian`（属于 02 模块）。
