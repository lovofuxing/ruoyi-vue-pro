# 07 老师（teacher）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 老师档案 = 系统用户的扩展资料（v4.1 修正 1）：`edu_teacher` 只存入职日期、教师级别、可授科目/课程、课时费标准、结算方式、教师状态。
- 身份信息（姓名、手机号、头像、账号状态）只读 `system_users`，老师表不重复存；创建老师 = 创建系统用户 + 建一行扩展资料。
- 同一用户可同时是老师与教务（Q3 已定），角色可叠加。
- 停用/离职：停用系统用户、保留老师档案与历史排课。
- 授课安排：按老师查看课表（只读聚合 05 课次）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30116 | 老师管理 | `/academic/teacher` | `edu:teacher:query`（PERM-010） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-050 | `edu:teacher:create` | 老师管理新增 |
| PERM-052 | `edu:teacher:update` | 老师管理修改 |
| PERM-051 | `edu:teacher:delete` | 老师管理删除 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-084 | POST | `/admin-api/edu/teacher/create` | `edu:teacher:create` | 老师新增 |
| API-085 | PUT | `/admin-api/edu/teacher/update` | `edu:teacher:update` | 老师修改 |
| API-086 | DELETE | `/admin-api/edu/teacher/delete?id=` | `edu:teacher:delete` | 老师删除 |
| API-087 | GET | `/admin-api/edu/teacher/get?id=` | `edu:teacher:query` | 老师查询详情 |
| API-088 | GET | `/admin-api/edu/teacher/page` | `edu:teacher:query` | 老师分页查询 |
| API-089 | GET | `/admin-api/edu/teacher/simple-list` | `edu:teacher:query` | 老师下拉列表 |
| API-090 | GET | `/admin-api/edu/teacher-available/list?teacherId=` | `edu:teacher:query` | 老师可约时间列表 |
| API-091 | POST | `/admin-api/edu/teacher-available/save` | `edu:teacher:update` | 保存老师可约时间（全量覆盖） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-14 | `edu_teacher` | 老师 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：system 用户与角色（框架，禁改区）。下游：04 班级（班主任）、05 排课（授课老师）。

## 6. 说明

- M3 + v4.1 修正 1：`user_id` 非空且唯一，`name/mobile/gender/avatar` 四列从老师表移除，身份信息统一读 `system_users`；迁移见 `MIGRATION-NOTES.md` M3。
