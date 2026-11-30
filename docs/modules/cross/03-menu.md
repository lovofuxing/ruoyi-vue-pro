# 菜单树与菜单种子（78 行）

菜单为全局表 `system_menu`（无 `tenant_id`），租户可见范围由套餐 `system_tenant_package.menu_ids` 裁剪。本设计**不改套餐、不改 `TenantPackageServiceImpl`**；上线时由平台运营把下列菜单勾进教育套餐。

## 1. 菜单树

| 一级 | 二级 | 路由 | 组件 | 权限点 |
|---|---|---|---|---|
| `30100` 销售中心 | — | `/sale` | Layout | — |
|  | `30101` 线索管理 | `/sale//sale/lead` | `edu/lead/index` | `edu:student:pool:query`（PERM-001） |
|  | `30102` 跟进管理 | `/sale//sale/follow-up` | `edu/follow-up/index` | `edu:follow-up:query`（PERM-002） |
|  | `30103` 试听记录 | `/sale//sale/trial` | `edu/trial/index` | `edu:trial:query`（PERM-003） |
|  | `30104` 预警提醒 | `/sale//sale/warning` | `edu/warning/index` | `edu:warning:query`（PERM-004） |
| `30110` 教务中心 | — | `/academic` | Layout | — |
|  | `30111` 学员管理 | `/academic//academic/student` | `edu/student/index` | `edu:student:query`（PERM-005） |
|  | `30112` 课程管理 | `/academic//academic/course` | `edu/course/index` | `edu:course:query`（PERM-006） |
|  | `30113` 班级管理 | `/academic//academic/class` | `edu/class/index` | `edu:class:query`（PERM-007） |
|  | `30114` 排课管理 | `/academic//academic/lesson` | `edu/lesson/index` | `edu:lesson:query`（PERM-008） |
|  | `30115` 点名考勤 | `/academic//academic/attendance` | `edu/attendance/index` | `edu:attendance:query`（PERM-009） |
|  | `30116` 老师管理 | `/academic//academic/teacher` | `edu/teacher/index` | `edu:teacher:query`（PERM-010） |
| `30120` 财务中心 | — | `/finance` | Layout | — |
|  | `30121` 订单管理 | `/finance//finance/order` | `edu/order/index` | `edu:order:query`（PERM-011） |
|  | `30122` 收款管理 | `/finance//finance/payment` | `edu/payment/index` | `edu:payment:query`（PERM-012） |
|  | `30123` 退费管理 | `/finance//finance/refund` | `edu/refund/index` | `edu:refund:query`（PERM-013） |
|  | `30124` 课时账户 | `/finance//finance/account` | `edu/account/index` | `edu:account:query`（PERM-014） |
|  | `30125` 课时对账 | `/finance//finance/reconcile` | `edu/reconcile/index` | `edu:reconcile:query`（PERM-015） |
| `30130` 数据中心 | — | `/data` | Layout | — |
|  | `30131` 经营汇总 | `/data//data/overview` | `edu/data/overview/index` | `edu:stat:query`（PERM-016） |
|  | `30132` 财务数据 | `/data//data/finance-data` | `edu/data/finance/index` | `edu:stat:finance`（PERM-017） |
| `30140` 机构设置 | — | `/setting` | Layout | — |
|  | `30141` 教育设置 | `/setting//setting/config` | `edu/setting/index` | `edu:config:query`（PERM-018） |
| `30150` 首页 | — | `/dashboard` | `edu/dashboard/index` | 无独立权限点（聚合页，卡片按各自权限渲染） |
| 隐藏路由 | 5 条详情页 | `/edu/*/detail/:id` | `edu/*/detail` | 继承列表页查询权限 |

## 2. 与参考系统对照

| 参考系统一级模块 | 本产品首发 | 说明 |
|---|---|---|
| 销售中心 | 做 | 线索/跟进/试听三个二级菜单 + 预警（P1） |
| 教务中心 | 做 | 学员/课程/班级/排课/点名/老师六个二级菜单 |
| 财务中心 | 做 | 订单/收款/退费/课时账户/对账五个二级菜单 |
| 数据中心 | 做 | 经营汇总 + 财务数据（P1：招生·教务·销售） |
| 机构设置 | 做 | 教育设置；员工/角色/日志复用 system、infra 既有页面 |
| 家校互动 | 不做 | 首发不上菜单，靠套餐裁剪 |
| 营销中心 | 不做 | 同上 |
| 跨校管理 | 不做 | 一校区=一租户，跨校区能力不建 |
| 增值服务 | 不做 | 同上 |

## 3. 种子 SQL

见 `sql/V1__edu_menu_seed.sql`（78 行，含按钮）。
