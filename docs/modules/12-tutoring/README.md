# 12 私教约课（tutoring）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 私教约课 = 老师安排自己的时间、不需要班级：学员对「老师的可约时段」预约，一对一到 1v3（D-34）。
- 老师可约时间：按星期维护时段（`edu_teacher_available`），每条设上座上限 1-3；同一老师时段不重叠，唯一键 `(tenant_id, teacher_id, week_day, start_time)`。
- 机构代约：教务、顾问在后台为学员约私教，校验时段启用、上座未满、学员未重复约同一时段、学员已购该课程（有有效课时账户）。
- 生成无班级课次：预约确认后转课次，`edu_lesson.class_id` 为空、`course_id` 取学员所购课程、`teacher_id` 取时段老师、`dec_count` 取课程每次扣课数；点名按 `dec_count` 扣课。
- 与班级约课共用一张预约单 `edu_reservation`（`biz_type=2`）与同一套状态机；差异只在 `biz_type` 的分流校验（私教看时段上座上限，班级看班级容量）。
- 首发只做机构侧代约，家长端约老师后期接入（D-33）；本轮不做分享链接、二维码、免登录令牌、H5 报名页、家长端登录、在线支付。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30119 | 私教约课 | `/academic/tutoring` | `edu:tutoring:query`（PERM-013） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-059 | `edu:tutoring:update` | 私教约课修改 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-128 | GET | `/admin-api/edu/teacher-available/list?teacherId=` | `edu:tutoring:query` | 私教可约时间列表 |
| API-129 | POST | `/admin-api/edu/teacher-available/save` | `edu:tutoring:update` | 保存私教可约时间（全量覆盖，上座上限 1-3） |
| API-130 | GET | `/admin-api/edu/teacher-available/slots?teacherId=&date=` | `edu:tutoring:query` | 某日可约时段与剩余名额（私教约课） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-29 | `edu_teacher_available` | 老师可约时间 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：03 课程（`teacher_level` 价目、`max_students`、`dec_lessons`）、07 老师、09 课时账户（是否已购）。下游：05 排课（无班级课次）、06 点名（扣课）、14 约课（共用预约单）。

## 6. 说明

- `OP-03`（私教形态）已关闭：不进班级、1v2/1v3、按老师级别定价、按次扣课（D-22 / D-27）。
- `D-34`：班级约课与私教约课是两个模块，预约单共用一张表、用 `biz_type` 分流。
- `OP-11`：名额设置 `edu_reservation_plan` 与排课计划 `edu_schedule_plan` 是否合并待 Jonny 拍板，文档按「保留两张」写。
