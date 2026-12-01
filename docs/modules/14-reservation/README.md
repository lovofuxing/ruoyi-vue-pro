# 14 约课（reservation）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 约课计划：课程 + 老师 + 星期 + 时段 + 教室 + 生效起止 + 可约人数，发布后学员可约（D-31）。
- 发布 / 关闭：草稿可编辑，发布后不接受计划改动，关闭后不再接受新约课，已约记录保留。
- 机构代约：教务在后台为学员约课，校验可约人数、每名学员上限与重复约课。
- 自助约课：按 `reservation.self.enabled` 开放分享链接/扫码，用免登录令牌进入，只看到可约时段并填姓名 + 手机号（OP-10）。
- 老师可约时间：按星期维护可约时段，1v1 约课以此时段为前置校验。
- 学员可约课程：按学员已购课时账户返回可约课程，未购买的课程不出现在自助页。
- 与排课、点名、扣课打通：约课记录转课次后由点名扣课，扣课仍按 `lesson_student.consume_course_id` 与 `consume_teacher_id`。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30118 | 约课管理 | `/academic/reservation` | `edu:reservation:query`（PERM-012） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-058 | `edu:reservation:update` | 约课管理修改 |
| PERM-056 | `edu:reservation:publish` | 约课管理发布/关闭 |
| PERM-057 | `edu:reservation:self` | 约课管理自助约课 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-134 | POST | `/admin-api/edu/reservation-plan/create` | `edu:reservation:update` | 新建约课计划 |
| API-135 | PUT | `/admin-api/edu/reservation-plan/update` | `edu:reservation:update` | 修改约课计划（仅草稿） |
| API-136 | DELETE | `/admin-api/edu/reservation-plan/delete?id=` | `edu:reservation:update` | 删除约课计划（已有约课时拒绝） |
| API-137 | GET | `/admin-api/edu/reservation-plan/get?id=` | `edu:reservation:query` | 约课计划详情 |
| API-138 | GET | `/admin-api/edu/reservation-plan/page` | `edu:reservation:query` | 约课计划分页 |
| API-139 | PUT | `/admin-api/edu/reservation-plan/publish?id=` | `edu:reservation:publish` | 发布约课计划 |
| API-140 | PUT | `/admin-api/edu/reservation-plan/close?id=` | `edu:reservation:publish` | 关闭约课计划 |
| API-141 | POST | `/admin-api/edu/reservation/create` | `edu:reservation:update` | 机构代学员约课 |
| API-142 | PUT | `/admin-api/edu/reservation/cancel?id=` | `edu:reservation:update` | 取消约课（开课前 N 小时） |
| API-143 | GET | `/admin-api/edu/reservation/page` | `edu:reservation:query` | 约课记录分页 |
| API-144 | GET | `/admin-api/edu/reservation/get?id=` | `edu:reservation:query` | 约课记录详情 |
| API-145 | GET | `/admin-api/edu/reservation/student-courses?studentId=` | `edu:reservation:query` | 学员可约课程（来自有效课时账户） |
| API-146 | POST | `/admin-api/edu/reservation/self` | `edu:reservation:self` | 自助约课（分享链接免登录令牌） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-27 | `edu_reservation_plan` | 约课计划 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-28 | `edu_reservation` | 约课记录 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-29 | `edu_teacher_available` | 老师可约时间 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：03 课程、07 老师、09 课时账户（可约课程）。下游：05 排课（转课次）、06 点名（扣课）、08 订单（先买后约校验）。

## 6. 说明

- M17：OP-08 裁决纳入首发，新增模块与 3 张表；菜单挂教务中心「约课管理」。
- 自助约课载体按 `OP-10`：首发分享链接/扫码（免登录令牌），家长端小程序/公众号留后续。
