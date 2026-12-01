# 05 排课与课次（schedule）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 课表：按周/月查看班级课次与老师课次。
- 排课计划：班级 + 课程 + 起止日期 + 每周时段规则（周几 / 几点 / 教室 / 老师），一次生成整期课次（D-25）。
- 课次调整：单条改时间/老师/教室、调课、停课；保存时校验老师、教室、学员三类冲突并返回冲突明细，操作人二次确认后才落库并把课次标记为「带冲突」（D-32）。
- 今日冲突课次：同日同老师或同教室时段重叠的课次列表（`FR-02`）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30114 | 排课管理 | `/academic/lesson` | `edu:lesson:query`（PERM-008） |
| 30117 | 排课计划 | `/academic/schedule-plan` | `edu:schedule:query`（PERM-011） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-045 | `edu:lesson:create` | 排课管理新增 |
| PERM-047 | `edu:lesson:update` | 排课管理修改 |
| PERM-046 | `edu:lesson:delete` | 排课管理删除 |
| PERM-051 | `edu:reservation:update` | 点名考勤修改 |
| PERM-055 | `edu:schedule:create` | 排课计划新增 |
| PERM-057 | `edu:schedule:update` | 排课计划修改 |
| PERM-056 | `edu:schedule:delete` | 排课计划删除 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-060 | POST | `/admin-api/edu/lesson/create` | `edu:lesson:create` | 课次新增 |
| API-061 | PUT | `/admin-api/edu/lesson/update` | `edu:lesson:update` | 课次修改 |
| API-062 | DELETE | `/admin-api/edu/lesson/delete?id=` | `edu:lesson:delete` | 课次删除 |
| API-063 | GET | `/admin-api/edu/lesson/get?id=` | `edu:lesson:query` | 课次查询详情 |
| API-064 | GET | `/admin-api/edu/lesson/page` | `edu:lesson:query` | 课次分页查询 |
| API-065 | GET | `/admin-api/edu/lesson/calendar` | `edu:lesson:query` | 课次日历查询 |
| API-066 | POST | `/admin-api/edu/lesson/batch-create` | `edu:lesson:create` | 课次batch-create |
| API-067 | PUT | `/admin-api/edu/lesson/cancel?id=` | `edu:lesson:update` | 课次取消 |
| API-068 | PUT | `/admin-api/edu/lesson/reschedule` | `edu:lesson:update` | 课次调课 |
| API-069 | POST | `/admin-api/edu/lesson/check-conflict` | `edu:lesson:query` | 课次check-conflict |
| API-070 | GET | `/admin-api/edu/lesson/conflict-today` | `edu:lesson:query` | 今日冲突课次（`FR-02`） |
| API-071 | GET | `/admin-api/edu/lesson/reserve-page` | `edu:reservation:query` | 可开放约课的课次分页（课次开放设置用，D-35） |
| API-072 | PUT | `/admin-api/edu/lesson/reserve-setting` | `edu:reservation:update` | 批量设置课次开放约课（课次开放设置，D-35） |
| API-073 | POST | `/admin-api/edu/schedule-plan/create` | `edu:schedule:create` | 新建排课计划（含时段规则） |
| API-074 | PUT | `/admin-api/edu/schedule-plan/update` | `edu:schedule:update` | 修改排课计划与时段规则 |
| API-075 | DELETE | `/admin-api/edu/schedule-plan/delete?id=` | `edu:schedule:delete` | 删除排课计划（已生成课次时拒绝） |
| API-076 | GET | `/admin-api/edu/schedule-plan/get?id=` | `edu:schedule:query` | 排课计划详情（含时段规则） |
| API-077 | GET | `/admin-api/edu/schedule-plan/page` | `edu:schedule:query` | 排课计划分页 |
| API-078 | POST | `/admin-api/edu/schedule-plan/generate?id=` | `edu:schedule:update` | 按计划规则批量生成课次（冲突按 lesson.conflict.mode 处理） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-09 | `edu_lesson` | 课次 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-10 | `edu_schedule_plan` | 排课计划 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-11 | `edu_schedule_rule` | 排课时段规则 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：04 班级、07 老师、03 课程。下游：06 点名（点名按课次）。

## 6. 说明

- 冲突模式默认值由 `teacher_hard` 改为 `all_warn`（D-09，Jonny 2026-11-29 裁决）。
