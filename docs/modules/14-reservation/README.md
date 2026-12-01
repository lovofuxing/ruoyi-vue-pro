# 14 班级约课（reservation）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 班级约课 = 学员对**已存在的课次**占座：课次由排课计划生成，教务在课次上开放约课（`edu_lesson.open_reserve` / `reserve_capacity` / `max_per_student`），学员由教务代约（D-31、D-35）。
- 本模块只有一张业务表 `edu_reservation`（`biz_type=1`）：`target_id` 指向课次 `edu_lesson.id`；不再有「约课计划 / 名额设置」表，可约资源就是课次本身（`OP-11` 关闭）。
- 页面含两部分：课次开放设置（按班级 + 日期范围批量勾选课次、设可约人数与每生上限）与预约单列表（代约、取消、审核、导出）。
- 约课成功后按 `reservation.auto-join-lesson` 决定路径：`true` 直接确认并在 `edu_lesson_student` 落一行（`join_reason=2`）；`false` 进 `5 待审核`，由 `edu:reservation:approve` 审核后入课。
- 人数不满按 `reservation.under-capacity-policy` 三档处理：1 照常上课（默认）/ 2 自动取消课次并退回课时 / 3 只提醒不取消（D-36）。
- 来源渠道与操作者：预约单记 `channel`（1 机构代约 / 2 家长自助 / 3 小程序 / 4 开放接口）与 `operator_id` + `operator_type`（1 员工 / 2 家长 / 3 学员本人）；首发只产生 `channel=1`、`operator_type=1`（D-33）。
- 首发只做机构侧：家长端自助后期接入，本轮不做分享链接、二维码、免登录令牌、H5 报名页、家长端登录、在线支付、家长自助改期。
- 私教约课不属本模块：一对一到 1v3 由 `12-tutoring` 负责，预约单共用同一张 `edu_reservation`（`biz_type=2`，`target_id` 指向 `edu_teacher_available.id`）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30118 | 约课管理 | `/academic/reservation` | `edu:reservation:query`（PERM-012） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-051 | `edu:reservation:update` | 约课管理修改 |
| PERM-058 | `edu:reservation:approve` | 约课管理approve |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-137 | POST | `/admin-api/edu/reservation/create` | `edu:reservation:update` | 机构代学员约课（两类共用，`biz_type` 分流校验） |
| API-138 | PUT | `/admin-api/edu/reservation/approve?id=` | `edu:reservation:approve` | 审核约课（`reservation.auto-join-lesson=false` 时把 `5 待审核` 置 `1 已确认` 并写课次学员行） |
| API-139 | PUT | `/admin-api/edu/reservation/cancel?id=` | `edu:reservation:update` | 取消约课（开课前 `reservation.cancel-before-hours` 小时外） |
| API-140 | GET | `/admin-api/edu/reservation/page` | `edu:reservation:query` | 约课记录分页（两类共用） |
| API-141 | GET | `/admin-api/edu/reservation/get?id=` | `edu:reservation:query` | 约课记录详情 |
| API-142 | GET | `/admin-api/edu/reservation/candidates?studentId=&targetId=&bizType=` | `edu:reservation:query` | 可约课程与可约性（班级取该班关联课程 ∩ 学员有效账户；私教取学员所购课程） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-27 | `edu_reservation` | 约课记录 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：05 排课（课次与开放设置）、04 班级与班级关联课程、09 课时账户（可约课程）。下游：06 点名（约课学员入课后点名扣课）、08 订单（先买后约校验）、12 私教约课（共用预约单与状态机）。

## 6. 说明

- `M17`：`OP-08` 裁决约课纳入首发；`D-34` 后本模块只做班级约课，私教约课在 `12-tutoring`。
- `OP-10` 已关闭（D-33）：首发只做机构侧代约，家长端后期接入；预留 `channel`、`operator_type` 与 `/edu/app-api/reservation/*` 契约占位。
- `OP-11` 已关闭（D-35）：删除 `edu_reservation_plan`，约课挂已存在课次，`edu_lesson` 加 `open_reserve` / `reserve_capacity` / `max_per_student`。
- 配置项 11 项（`D-36`）：租户级 8 项 `reservation.*`、私教级 3 项 `tutoring.*`、课次级 3 列在 `edu_lesson`。
