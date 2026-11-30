# 06 点名与考勤（attendance）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 点名：出勤、缺勤、请假、补课四种结果；按课次列出在读学员。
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
| PERM-045 | `edu:attendance:check` | 点名考勤点名 |
| PERM-047 | `edu:attendance:update` | 点名考勤修改 |
| PERM-046 | `edu:attendance:revoke` | 点名考勤撤销 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-069 | GET | `/admin-api/edu/attendance/list-by-lesson?lessonId=` | `edu:attendance:query` | 点名按课次列表 |
| API-070 | POST | `/admin-api/edu/attendance/check` | `edu:attendance:check` | 单个点名 |
| API-071 | POST | `/admin-api/edu/attendance/batch-check` | `edu:attendance:check` | 批量点名 |
| API-072 | PUT | `/admin-api/edu/attendance/update-status` | `edu:attendance:update` | 改状态（含冲正） |
| API-073 | PUT | `/admin-api/edu/attendance/revoke` | `edu:attendance:revoke` | 撤销 |
| API-074 | GET | `/admin-api/edu/attendance/page` | `edu:attendance:query` | 点名记录 |
| API-075 | GET | `/admin-api/edu/attendance/student-page?studentId=` | `edu:attendance:query` | 学员上课记录 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-10 | `edu_attendance` | 点名记录 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：05 课次、04 班级、09 账户。下游：09 课时流水、10 对账。

## 6. 说明

- 扣课规则 D-05：出勤扣、缺勤扣、请假不扣、补课不扣；对应租户开关 `attendance.absent.deduct=true`、`attendance.leave.deduct=false`、`attendance.makeup.deduct=false`。
