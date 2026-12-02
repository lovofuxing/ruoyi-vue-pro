# 15 课后作业（homework）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 机构侧布置：校长 / 教务给班级（可关联到具体课次）布置作业，支持草稿、发布、撤回、修改、删除。
- 首发只做布置侧；学员 / 家长在线提交、完成登记、批改打分、催交提醒一律不做（`D-40`、`OP-13`），因此本期没有作业-学员关联表，也没有「应交 / 已交」统计。
- 班级详情页「课后作业」页签与教务中心「课后作业」页面共用同一组接口。
- 老师只读：可查看本租户内全部班级的作业列表与详情，不能布置、发布、撤回、修改、删除；首发不做按班级的数据范围过滤。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30143 | 课后作业 | `/academic/homework` | `edu:homework:query`（PERM-079） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-079 | `edu:homework:query` | 列表、详情（菜单级权限，同时挂在页签可见性上） |
| PERM-080 | `edu:homework:publish` | 布置 / 修改 / 发布 / 撤回 / 删除作业（按钮 30257） |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-147 | GET | `/admin-api/edu/homework/page` | `edu:homework:query` | 作业分页 |
| API-148 | GET | `/admin-api/edu/homework/get?id=` | `edu:homework:query` | 作业详情 |
| API-149 | POST | `/admin-api/edu/homework/create` | `edu:homework:publish` | 新增作业（草稿） |
| API-150 | PUT | `/admin-api/edu/homework/update` | `edu:homework:publish` | 修改作业（仅草稿） |
| API-151 | PUT | `/admin-api/edu/homework/status` | `edu:homework:publish` | 发布（0→1）/ 撤回（1→0） |
| API-152 | DELETE | `/admin-api/edu/homework/delete?id=` | `edu:homework:publish` | 删除作业（仅草稿） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。错误码 2 条：`HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_STATUS_INVALID` `1_003_015_001`。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-30 | `edu_homework` | 课后作业 | `TenantBaseDO` | 无（一校区=一租户，`D-02`） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。本期不建作业-学员关联表。

## 5. 依赖

上游：04 班级（班级名称与 `classId` 来源）、05 课次（可选关联）、`infra_file`（附件上传）、`system_users`（布置人姓名，经 `AdminUserApi` 批量取）。

下游：无。作业数据不进入课时账户与对账（作业不产生课时流水）。

## 6. 说明

- 只做布置侧（`D-40`）：不产生任何学员维度数据，列表不展示学员维度的完成情况统计。
- 状态机（`D-44`）：`0 草稿 ↔ 1 已发布`（发布 / 撤回），`1 → 2 已截止`（到期），`2` 为终态；只有草稿可改、可删。
- 截止状态双判定（`D-45`）：读时按 `due_time` 判定，每日任务只负责把 `status` 落库。
- 附件只存 URL（`D-46`）：复用 `infra_file`，本模块不新增上传接口、不建文件表。
