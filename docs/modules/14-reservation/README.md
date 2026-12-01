# 14 班级约课（reservation）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 班级约课 = 学员对**班级**上课：机构为某班开放名额设置，学员（由教务代操作）在开放时段预约，满班后转课次（D-34）。
- 名额设置：绑定班级（`class_id` 必填）+ 星期 + 时段 + 教室 + 生效起止 + 可约人数 + 每名学员上限，发布后接受约课（D-31）。
- 发布 / 关闭：草稿可编辑，发布后不接受改动，关闭后不再接受新约课，已约记录保留。
- 机构代约：教务在后台为学员约课，校验班级、课程、容量、每名学员上限与重复约课；课程取自该班关联课程（`edu_class_course`，D-30）。
- 来源渠道与操作者：预约单记 `channel`（1 机构代约 / 2 家长自助 / 3 小程序 / 4 开放接口）与 `operator_id` + `operator_type`（1 员工 / 2 家长 / 3 学员本人）；首发只产生 `channel=1`、`operator_type=1`（D-33）。
- 首发只做机构侧：家长端自助后期接入，本轮不做分享链接、二维码、免登录令牌、H5 报名页、家长端登录、在线支付、家长自助改期。
- 与排课、点名、扣课打通：约课记录转课次后由点名扣课，扣课仍按 `lesson_student.consume_course_id` 与 `consume_teacher_id`。
- 私教约课不属本模块：一对一到 1v3 由 `12-tutoring` 负责，预约单共用同一张 `edu_reservation`（`biz_type=2`）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30118 | 约课管理 | `/academic/reservation` | `edu:reservation:query`（PERM-012） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-058 | `edu:reservation:update` | 约课管理修改 |
| PERM-057 | `edu:reservation:publish` | 约课管理发布/关闭 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-135 | POST | `/admin-api/edu/reservation-plan/create` | `edu:reservation:update` | 新建班级约课名额设置（`classId` 必填） |
| API-136 | PUT | `/admin-api/edu/reservation-plan/update` | `edu:reservation:update` | 修改名额设置（仅草稿） |
| API-137 | DELETE | `/admin-api/edu/reservation-plan/delete?id=` | `edu:reservation:update` | 删除名额设置（已有约课时拒绝） |
| API-138 | GET | `/admin-api/edu/reservation-plan/get?id=` | `edu:reservation:query` | 名额设置详情 |
| API-139 | GET | `/admin-api/edu/reservation-plan/page` | `edu:reservation:query` | 名额设置分页（按班级筛选） |
| API-140 | PUT | `/admin-api/edu/reservation-plan/publish?id=` | `edu:reservation:publish` | 发布名额设置 |
| API-141 | PUT | `/admin-api/edu/reservation-plan/close?id=` | `edu:reservation:publish` | 关闭名额设置 |
| API-142 | POST | `/admin-api/edu/reservation/create` | `edu:reservation:update` | 机构代学员约课（两类共用，`biz_type` 分流校验） |
| API-143 | PUT | `/admin-api/edu/reservation/cancel?id=` | `edu:reservation:update` | 取消约课（开课前 N 小时） |
| API-144 | GET | `/admin-api/edu/reservation/page` | `edu:reservation:query` | 约课记录分页（两类共用） |
| API-145 | GET | `/admin-api/edu/reservation/get?id=` | `edu:reservation:query` | 约课记录详情 |
| API-146 | GET | `/admin-api/edu/reservation/class-courses?studentId=&classId=` | `edu:reservation:query` | 班级可约课程（该班课程 ∩ 学员有效账户） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-27 | `edu_reservation_plan` | 班级约课名额设置 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-28 | `edu_reservation` | 约课记录 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：04 班级与班级关联课程、09 课时账户（可约课程）。下游：05 排课（转课次）、06 点名（扣课）、08 订单（先买后约校验）、12 私教约课（共用预约单）。

## 6. 说明

- `M17`：OP-08 裁决纳入首发；`D-34` 后本模块只做班级约课，私教约课移到 `12-tutoring`。
- `OP-10` 已关闭（D-33）：首发只做机构侧代约，家长端后期接入；预留 `channel`、`operator_type` 与 `/edu/app-api/reservation/*` 契约占位。
- `OP-11`：名额设置与排课计划字段重叠，待 Jonny 决定是否合并；文档按「保留两张」写。
