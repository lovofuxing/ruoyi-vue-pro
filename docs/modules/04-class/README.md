# 04 班级与分班（class）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 班级：课程、名称、班主任、教室、容量、状态；不含计划起止日期（实际由排课与结课决定，「预排课次」是展示值不作计划字段）。
- 班级级教学参数 8 项：每次扣减课时、每次授课课时、单次时长、开课人数下限、请假扣课模式、未到是否扣课、是否允许被约/被选、是否可超额；取值为 0 时回退课程默认值，班级级非 0 值覆盖课程级。
- 分班：学员加入/移出班级、容量校验、重复校验；转班、退班、结课。
- 分班与订单解耦（v4.1 修正 4）：入班只表达「谁在这个班上这门课」，不校验是否买过、买了多少。
- `edu_class_student` 增 `consume_course_id`（默认消费课程，点名按它扣课）与 `reason`（报名/补课/试听/转班）。
- 班级不承担扣课职责：扣哪门课由课次学员的实际消费课程决定（D-26、D-28）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30113 | 班级管理 | `/academic/class` | `edu:class:query`（PERM-007） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-042 | `edu:class:create` | 班级管理新增 |
| PERM-044 | `edu:class:update` | 班级管理修改 |
| PERM-043 | `edu:class:delete` | 班级管理删除 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-048 | POST | `/admin-api/edu/class/create` | `edu:class:create` | 班级新增 |
| API-049 | PUT | `/admin-api/edu/class/update` | `edu:class:update` | 班级修改 |
| API-050 | DELETE | `/admin-api/edu/class/delete?id=` | `edu:class:delete` | 班级删除 |
| API-051 | GET | `/admin-api/edu/class/get?id=` | `edu:class:query` | 班级查询详情 |
| API-052 | GET | `/admin-api/edu/class/page` | `edu:class:query` | 班级分页查询 |
| API-053 | GET | `/admin-api/edu/class/simple-list` | `edu:class:query` | 班级下拉列表 |
| API-054 | GET | `/admin-api/edu/class/student-page?classId=` | `edu:class:query` | 班级student-page |
| API-055 | POST | `/admin-api/edu/class/add-student` | `edu:class:update` | 班级add-student |
| API-056 | PUT | `/admin-api/edu/class/remove-student` | `edu:class:update` | 班级remove-student |
| API-057 | POST | `/admin-api/edu/class/add-students` | `edu:class:update` | 班级add-students |
| API-058 | GET | `/admin-api/edu/class/course-list?classId=` | `edu:class:query` | 班级课程集合列表（D-30、D-37） |
| API-079 | POST | `/admin-api/edu/class/transfer-student` | `edu:class:update` | 转班（同课程，D-38） |

`API-059` `/admin-api/edu/class/update-courses` 已作废（D-37）：班级课程随 `API-048` / `API-049` 同事务提交，编号留空不复用。

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-07 | `edu_class` | 班级 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-08 | `edu_class_student` | 班级学员 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-26 | `edu_class_course` | 班级课程集合（唯一班级—课程关系） | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：03 课程、07 老师、02 学员。下游：05 排课（按班级排课）、06 点名。

## 6. 说明

- v4.1 修正 4：撤销「订单-分班强制关联」，补 `consume_course_id` 与 `reason` 两列；不做主班标识（D-28；`OP-06` 已关闭）。
