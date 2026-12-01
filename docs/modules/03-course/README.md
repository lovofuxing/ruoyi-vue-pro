# 03 课程与收费（course）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 课程：名称、编码、班型（`class_type`）、售卖形态（`sale_mode`）、扣课方式、标准课时、单次时长、标准单价、有效期、状态。
- 收费标准：一门课可有多条价目（课时包 / 周期班 / 一对一），开单时选标准，改价留痕（`edu_course_price`）。
- 售卖形态互斥：同一账户（学员 + 课程 + 老师）内只允许一种 `sale_mode`，不同老师各自建账户（M7 + v4.1 修正 5 / D-17）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30112 | 课程管理 | `/academic/course` | `edu:course:query`（PERM-006） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-036 | `edu:course:create` | 课程管理新增 |
| PERM-041 | `edu:course:update` | 课程管理修改 |
| PERM-037 | `edu:course:delete` | 课程管理删除 |
| PERM-038 | `edu:course:price:create` | 课程管理新增 |
| PERM-040 | `edu:course:price:update` | 课程管理修改 |
| PERM-039 | `edu:course:price:delete` | 课程管理删除 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-037 | POST | `/admin-api/edu/course/create` | `edu:course:create` | 课程新增 |
| API-038 | PUT | `/admin-api/edu/course/update` | `edu:course:update` | 课程修改 |
| API-039 | DELETE | `/admin-api/edu/course/delete?id=` | `edu:course:delete` | 课程删除 |
| API-040 | GET | `/admin-api/edu/course/get?id=` | `edu:course:query` | 课程查询详情 |
| API-041 | GET | `/admin-api/edu/course/page` | `edu:course:query` | 课程分页查询 |
| API-042 | GET | `/admin-api/edu/course/simple-list` | `edu:course:query` | 课程下拉列表 |
| API-043 | PUT | `/admin-api/edu/course/update-status` | `edu:course:update` | 课程update-status |
| API-044 | POST | `/admin-api/edu/course-price/create` | `edu:course:price:create` | 新增课程标准收费 |
| API-045 | PUT | `/admin-api/edu/course-price/update` | `edu:course:price:update` | 修改课程标准收费 |
| API-046 | DELETE | `/admin-api/edu/course-price/delete?id=` | `edu:course:price:delete` | 删除课程标准收费（被引用时拒绝） |
| API-047 | GET | `/admin-api/edu/course-price/list?courseId=` | `edu:course:query` | 课程可用价目列表（开单选价用） |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-05 | `edu_course` | 课程 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-06 | `edu_course_price` | 课程标准收费 | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：11 设置（字典）。下游：04 班级、08 订单（开单选价）、09 账户（形态必须一致）。

## 6. 说明

- `class_type` 语义由「1一对一 2班课」改为「1 一对一 / 2 一对多（班课）」，取值不变、含义以 M4 为准。
- 收费标准是新增表（M2），旧设计只有课程上的单一单价。
