# 11 机构设置（setting）

> 编号规范：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`、风险 `RISK-`、待决项 `OP-`；本模块编号均可在 `../cross/` 总表反查。

## 1. 范围

- 教育设置：28 项租户配置，按 10 组展示，保存即生效（下一笔业务生效，不回算存量）。
- 节假日维护：机构登记的停课日期，供 `05-schedule` 排课计划「排除节假日」只读引用。
- 员工管理：复用 system 用户/角色/菜单（不新建页面、不新建权限点）。
- 操作日志：复用 infra 操作日志（不新建页面）。
- 租户开通初始化清单：本轮只登记、不实现（D-14）。

## 2. 菜单与权限点

| 菜单 id | 菜单名 | 路由 | 页面权限点 |
|---|---|---|---|
| 30141 | 教育设置 | `/setting/config` | `edu:config:query`（PERM-021） |
| 30142 | 节假日维护 | `/setting/holiday` | `edu:holiday:query`（PERM-077） |

按钮权限点见 `../cross/02-permissions.md`；本模块涉及：

| 权限点 | 权限码 | 用途 |
|---|---|---|
| PERM-076 | `edu:config:update` | 教育设置修改 |
| PERM-077 | `edu:holiday:query` | 节假日列表查询（菜单权限） |
| PERM-078 | `edu:holiday:update` | 节假日新增/修改/删除 |

## 3. 接口清单

| 编号 | 方法 | 路径 | 权限点 | 说明 |
|---|---|---|---|---|
| API-126 | GET | `/admin-api/edu/config/list` | `edu:config:query` | 教育设置列表查询 |
| API-127 | PUT | `/admin-api/edu/config/update` | `edu:config:update` | 教育设置修改 |
| API-128 | POST | `/admin-api/edu/tenant/init` | `edu:config:update` | 幂等初始化当前租户（角色/授权/配置/字典） |
| API-129 | GET | `/admin-api/edu/tenant/init-status` | `edu:config:query` | 查询初始化状态 |
| API-143 | GET | `/admin-api/edu/holiday/list` | `edu:holiday:query` | 节假日列表查询 |
| API-144 | POST | `/admin-api/edu/holiday/save` | `edu:holiday:update` | 新增/修改节假日 |
| API-145 | DELETE | `/admin-api/edu/holiday/delete` | `edu:holiday:update` | 删除节假日 |

完整入参、出参与错误码见本模块 `design.md` 第 2 节。

## 4. 数据表

| 编号 | 表名 | 说明 | 继承基类 | 校区字段 |
|---|---|---|---|---|
| TBL-24 | `edu_tenant_config` | 租户教育配置 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-25 | `edu_import_log` | 导入日志 | `TenantBaseDO` | 无（一校区=一租户） |
| TBL-29 | `edu_holiday` | 节假日 / 停课日期（排课排除节假日的来源） | `TenantBaseDO` | 无（一校区=一租户） |

字段、索引与多租户说明见本模块 `design.md` 第 1 节与 `prd.md` 第 4 节。

## 5. 依赖

上游：system/infra（框架，禁改区）。下游：全部业务模块读取配置。

## 6. 说明

- 字典统一走全局 `system_dict_*`（D-15），本模块不再提供字典维护页面与接口。
- 租户开通初始化接口保留登记（`API-128` 初始化 / `API-129` 状态查询），实现排期见 D-14。
