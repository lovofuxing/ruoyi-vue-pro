# 06 点名与考勤（attendance）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 点名：出勤、缺勤、请假、补课四种结果；课次学员表同时承载名单、签到、实扣与消费课程（D-26）。
- 批量点名：一次提交整班点名结果，30 条以内同步返回。
- 撤销：点名后 60 天内可撤销，撤销写负向流水回补课时（联动 09）。
- 扣课规则：出勤扣、缺勤扣、请假不扣、补课不扣（D-05）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30115 | 点名考勤 | `/academic/attendance` | `edu:attendance:query`（PERM-009） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-048 | `edu:attendance:check` | 点名考勤点名 |
| PERM-050 | `edu:attendance:update` | 点名考勤修改 |
| PERM-049 | `edu:attendance:revoke` | 点名考勤撤销 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-079 | GET | `/admin-api/edu/lesson-student/list-by-lesson?lessonId=` | `edu:attendance:query` | lesson-student按课次列表 |
| API-080 | POST | `/admin-api/edu/lesson-student/check` | `edu:attendance:check` | 单个点名 |
| API-081 | POST | `/admin-api/edu/lesson-student/batch-check` | `edu:attendance:check` | 批量点名 |
| API-082 | PUT | `/admin-api/edu/lesson-student/update-status` | `edu:attendance:update` | 改状态（含冲正） |
| API-083 | PUT | `/admin-api/edu/lesson-student/revoke` | `edu:attendance:revoke` | 撤销 |
| API-084 | GET | `/admin-api/edu/lesson-student/page` | `edu:attendance:query` | 课次学员记录 |
| API-085 | GET | `/admin-api/edu/lesson-student/student-page?studentId=` | `edu:attendance:query` | 学员上课记录 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-12 | `edu_lesson_student` | 课次学员 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-13 | `edu_lesson_teacher` | 课次老师 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：05 课次、04 班级、09 账户。下游：09 课时流水、10 对账。

## 6. 说明

- 扣课规则 D-05：出勤扣、缺勤扣、请假不扣、补课不扣；对应租户开关 `attendance.absent.deduct=true`、`attendance.leave.deduct=false`、`attendance.makeup.deduct=false`。
