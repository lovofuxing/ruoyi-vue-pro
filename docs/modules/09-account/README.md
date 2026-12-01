# 09 课时账户（account）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 账户：`(student_id, course_id, teacher_id)` 租户内唯一，余额 = 各批次剩余之和（M5 + v4.1 修正 3；班课 `teacher_id = 0`）。
- 批次：一次报名一条入账批次（购买 + 赠送），有效期按批次独立。
- 流水：购买、上课扣减、撤销、调整、赠送、退费、过期七类，`lessons` 有符号。
- 欠课时清单：`remaining_lessons < 0` 的账户，按剩余课时升序（`FR-09-08`）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30124 | 课时账户 | `/finance/account` | `edu:account:query`（PERM-016） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-067 | `edu:account:adjust` | 课时账户调整 |
| PERM-069 | `edu:account:freeze` | 课时账户冻结 |
| PERM-070 | `edu:account:unfreeze` | 课时账户解冻 |
| PERM-068 | `edu:account:export` | 课时账户导出 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-110 | GET | `/admin-api/edu/student-course/list-by-student?studentId=` | `edu:account:query` | 课时账户按学员列表 |
| API-111 | GET | `/admin-api/edu/student-course/get?id=` | `edu:account:query` | 课时账户查询详情 |
| API-112 | GET | `/admin-api/edu/student-course/page` | `edu:account:query` | 课时账户分页查询 |
| API-113 | GET | `/admin-api/edu/student-course/consume-page` | `edu:account:query` | 流水分页 |
| API-114 | POST | `/admin-api/edu/student-course/adjust` | `edu:account:adjust` | 手工调整（只写流水） |
| API-115 | PUT | `/admin-api/edu/student-course/freeze?id=` | `edu:account:freeze` | 课时账户freeze |
| API-116 | PUT | `/admin-api/edu/student-course/unfreeze?id=` | `edu:account:unfreeze` | 课时账户unfreeze |
| API-117 | GET | `/admin-api/edu/account/negative-page` | `edu:account:query` | 欠课时学员清单（`FR-09-08`） |
| API-118 | GET | `/admin-api/edu/account/negative-export` | `edu:account:export` | 欠课时学员清单导出（`FR-09-08`） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-19 | `edu_student_course` | 学员课时账户 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-20 | `edu_account_batch` | 课时入账批次 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-21 | `edu_lesson_consume` | 课消流水 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：08 订单（建账户与批次）、06 点名（扣课）。下游：10 对账（快照）。

## 6. 说明

- M5 是破坏性重构：旧表一订单一账户，新表 `(student_id, course_id, teacher_id)` 唯一 + 批次表（班课 `teacher_id=0`）；迁移方案见 `MIGRATION-NOTES.md`。
- 流水表 `edu_lesson_consume` 新增 `batch_id`，历史流水需按订单回填。
