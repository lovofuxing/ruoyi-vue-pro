# 05 排课与课次（schedule）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 课表：按周/月查看班级课次与老师课次。
- 排课：单次排课、批量排课、调课、停课；老师与教室冲突按 `lesson.conflict.mode` 处理（默认 `all_warn` 只警告）。
- 今日冲突课次：同日同老师或同教室时段重叠的课次列表（`FR-02`）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30114 | 排课管理 | `/academic/lesson` | `edu:lesson:query`（PERM-008） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-042 | `edu:lesson:create` | 排课管理新增 |
| PERM-044 | `edu:lesson:update` | 排课管理修改 |
| PERM-043 | `edu:lesson:delete` | 排课管理删除 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-058 | POST | `/admin-api/edu/lesson/create` | `edu:lesson:create` | 课次新增 |
| API-059 | PUT | `/admin-api/edu/lesson/update` | `edu:lesson:update` | 课次修改 |
| API-060 | DELETE | `/admin-api/edu/lesson/delete?id=` | `edu:lesson:delete` | 课次删除 |
| API-061 | GET | `/admin-api/edu/lesson/get?id=` | `edu:lesson:query` | 课次查询详情 |
| API-062 | GET | `/admin-api/edu/lesson/page` | `edu:lesson:query` | 课次分页查询 |
| API-063 | GET | `/admin-api/edu/lesson/calendar` | `edu:lesson:query` | 课次日历查询 |
| API-064 | POST | `/admin-api/edu/lesson/batch-create` | `edu:lesson:create` | 课次batch-create |
| API-065 | PUT | `/admin-api/edu/lesson/cancel?id=` | `edu:lesson:update` | 课次取消 |
| API-066 | PUT | `/admin-api/edu/lesson/reschedule` | `edu:lesson:update` | 课次调课 |
| API-067 | POST | `/admin-api/edu/lesson/check-conflict` | `edu:lesson:query` | 课次check-conflict |
| API-068 | GET | `/admin-api/edu/lesson/conflict-today` | `edu:lesson:query` | 今日冲突课次（`FR-02`） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-09 | `edu_lesson` | 课次 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：04 班级、07 老师、03 课程。下游：06 点名（点名按课次）。

## 6. 说明

- 冲突模式默认值由 `teacher_hard` 改为 `all_warn`（D-09，Jonny 2026-11-29 裁决）。
