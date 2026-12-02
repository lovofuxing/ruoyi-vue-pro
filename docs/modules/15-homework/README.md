# 15 课后作业（homework）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 机构侧作业登记：老师给班级（可关联到具体课次）布置作业，登记学员提交与批改结果。
- 首发只做机构侧登记，不含家长端与学员端在线提交（`D-46`）；「提交」指老师按线下结果登记。
- 班级详情页「课后作业」页签与教务中心「课后作业」页面共用同一组接口。
- 提交记录懒创建（`D-43`）：发布作业时不批量插行，登记某个学员时插入该学员的行。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30143 | 课后作业 | `/academic/homework` | `edu:homework:query`（PERM-079） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-080 | `edu:homework:publish` | 布置 / 修改 / 发布 / 删除作业 |
| PERM-081 | `edu:homework:record` | 登记提交与批改 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-147 | GET | `/admin-api/edu/homework/page` | `edu:homework:query` | 作业分页 |
| API-148 | POST | `/admin-api/edu/homework/create` | `edu:homework:publish` | 新增作业（草稿） |
| API-149 | PUT | `/admin-api/edu/homework/update` | `edu:homework:publish` | 修改作业（仅草稿） |
| API-150 | PUT | `/admin-api/edu/homework/publish?id=` | `edu:homework:publish` | 发布作业 |
| API-151 | DELETE | `/admin-api/edu/homework/delete?id=` | `edu:homework:publish` | 删除作业（仅草稿） |
| API-152 | GET | `/admin-api/edu/homework/record-page?homeworkId=` | `edu:homework:query` | 提交记录分页（含未交名单） |
| API-153 | POST | `/admin-api/edu/homework/record-save` | `edu:homework:record` | 登记提交 / 批改 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-30 | `edu_homework` | 课后作业 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-31 | `edu_homework_record` | 作业提交记录 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：04 班级（班级与在读名单）、05 课次（可选关联）、`infra_file`（附件上传）、`system_users`（布置人 / 操作人姓名，经 `AdminUserApi` 批量取）。

下游：无。作业数据不进入课时账户与对账（作业不产生课时流水）。

## 6. 说明

- 作业不扣课时：`edu_homework` 与 `edu_homework_record` 都不写 `edu_lesson_consume`。
- 已发布作业不可改、不可删（`D-44`）；要改先删草稿重发，已发布作业的修改能力留给后续「撤回」票。
- 截止状态双判定（`D-45`）：读时按 `due_time` 判定，每日任务只负责把 `status` 落库。
- 应交名单实时取 `edu_class_student.status = 1`，历史记录行不随退班删除（`RISK-17`）。