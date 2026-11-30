# 02 学员（student）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 学员档案：姓名、性别、生日、手机号、学校、年级、来源、状态；不设业务编号（OP-01 关闭，D-19），对外显示姓名 + 手机号后 4 位；敏感字段（身份证、住址）按字段级权限脱敏。
- 监护人：一个学员最多 3 个监护人，至少 1 个主联系人。
- 报读视图：按学员查看 09 模块的课时账户与批次，只读聚合。
- 导入导出：Excel 模板导入（同步，≤500 行）、按条件导出（≤2000 行）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30111 | 学员管理 | `/academic/student` | `edu:student:query`（PERM-005） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-028 | `edu:student:create` | 学员管理新增 |
| PERM-033 | `edu:student:update` | 学员管理修改 |
| PERM-029 | `edu:student:delete` | 学员管理删除 |
| PERM-032 | `edu:student:status` | 学员管理状态变更 |
| PERM-030 | `edu:student:export` | 学员管理导出 |
| PERM-031 | `edu:student:import` | 学员管理导入 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-020 | POST | `/admin-api/edu/student/create` | `edu:student:create` | 新建学员 |
| API-021 | PUT | `/admin-api/edu/student/update` | `edu:student:update` | 修改 |
| API-022 | DELETE | `/admin-api/edu/student/delete?id=` | `edu:student:delete` | 删除（校验账户） |
| API-023 | DELETE | `/admin-api/edu/student/delete-list?ids=` | `edu:student:delete` | 批量删除 |
| API-024 | GET | `/admin-api/edu/student/get?id=` | `edu:student:query` | 详情 |
| API-025 | GET | `/admin-api/edu/student/page` | `edu:student:query` | 分页 |
| API-026 | GET | `/admin-api/edu/student/simple-list` | `edu:student:query` | 下拉（id+name+studentNo） |
| API-027 | PUT | `/admin-api/edu/student/update-status` | `edu:student:status` | 标记流失/结课（受状态机约束） |
| API-028 | GET | `/admin-api/edu/student/check-mobile?mobile=` | `edu:student:query` | 查重 |
| API-029 | GET | `/admin-api/edu/student/export` | `edu:student:export` | 导出 |
| API-030 | GET | `/admin-api/edu/student/get-import-template` | `edu:student:import` | 模板 |
| API-031 | POST | `/admin-api/edu/student/import` | `edu:student:import` | 导入 |
| API-032 | GET | `/admin-api/edu/student-guardian/list?studentId=` | `edu:student:query` | 监护人列表查询 |
| API-033 | POST | `/admin-api/edu/student-guardian/create` | `edu:student:update` | 监护人新增 |
| API-034 | PUT | `/admin-api/edu/student-guardian/update` | `edu:student:update` | 监护人修改 |
| API-035 | DELETE | `/admin-api/edu/student-guardian/delete?id=` | `edu:student:update` | 监护人删除 |
| API-036 | PUT | `/admin-api/edu/student-guardian/set-primary?id=` | `edu:student:update` | 监护人set-primary |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-03 | `edu_student` | 学员（线索同表，D-01） | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-04 | `edu_student_guardian` | 学员监护人 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：01 线索（潜在学员）、11 设置（租户配置）。下游：04 班级、08 订单、09 账户、10 对账。

## 6. 说明

- 学员编号已定（D-19 / OP-01 关闭）：不设业务编号，`edu_student` 不含 `student_no` 字段与唯一键；对外显示姓名 + 手机号后 4 位。
- 敏感字段定义见 `cross/02-permissions.md` 的字段级权限一节。
