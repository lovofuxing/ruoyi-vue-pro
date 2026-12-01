# 11 机构设置 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-24 `edu_tenant_config`

- 说明：租户教育配置
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`TenantConfigDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `config_key` | `varchar(100)` | NO | `NULL` | 配置键 |
| `config_group` | `varchar(50)` | NO | `''` | 配置分组：机构设置 / 系统设置 |
| `value` | `varchar(500)` | NO | `NULL` | 配置值 |
| `remark` | `varchar(500)` | YES | `NULL` | 说明 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_key` | `tenant_id`, `config_key` |

### TBL-25 `edu_import_log`

- 说明：导入日志
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ImportLogDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `biz_type` | `varchar(50)` | NO | `NULL` | 业务类型：student/order/account |
| `file_name` | `varchar(255)` | YES | `NULL` | 文件名 |
| `file_url` | `varchar(512)` | YES | `NULL` | 文件地址 |
| `total_rows` | `int` | NO | `0` | 总行数 |
| `success_rows` | `int` | NO | `0` | 成功行数 |
| `fail_rows` | `int` | NO | `0` | 失败行数 |
| `fail_detail` | `text` | YES | `NULL` | 失败明细 JSON |
| `status` | `tinyint` | NO | `0` | 状态：0处理中 1成功 2部分失败 3失败 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_biz_time` | `tenant_id`, `biz_type`, `create_time` |

### TBL-29 `edu_holiday`

- 说明：节假日 / 停课日期，排课计划「排除节假日」（`exclude_holiday=1`）跳过生成的数据来源；由本模块维护，`05-schedule` 只读（见 `../05-schedule/design.md` §5）
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`HolidayDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `holiday_date` | `date` | NO | `NULL` | 停课日期 |
| `name` | `varchar(32)` | NO | `NULL` | 名称（如 国庆节） |
| `type` | `tinyint` | NO | `2` | 类型：1 法定节假日 2 机构自定义停课 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_date` | `tenant_id`, `holiday_date`, `deleted` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-126 | GET | `/admin-api/edu/config/list` | `edu:config:query` | 无请求参数 | List<EduConfigRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 教育设置列表查询 |
| API-127 | PUT | `/admin-api/edu/config/update` | `edu:config:update` | EduConfigSaveReqVO（批量，`List` 内嵌） | Boolean | `CONFIG_KEY_NOT_EXISTS` 1_003_012_000；`EDU_PARAM_ERROR` 1_003_000_000 | 教育设置修改 |
| API-128 | POST | `/admin-api/edu/tenant/init` | `edu:config:update` | 无请求参数 | EduTenantInitRespVO | `EDU_PARAM_ERROR` 1_003_000_000 | 幂等初始化当前租户（角色/授权/配置/字典） |
| API-129 | GET | `/admin-api/edu/tenant/init-status` | `edu:config:query` | 无请求参数 | EduTenantInitStatusRespVO | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 查询初始化状态 |
| API-143 | GET | `/admin-api/edu/holiday/list` | `edu:holiday:query` | EduHolidayListReqVO（`year` int 可空，不传返回全部） | List<EduHolidayRespVO>（`id`、`holidayDate`、`name`、`type`） | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 节假日列表查询 |
| API-144 | POST | `/admin-api/edu/holiday/save` | `edu:holiday:update` | EduHolidaySaveReqVO（`id` 可空，有 id 为修改；`holidayDate`、`name`、`type`） | Long（主键） | `HOLIDAY_DATE_DUPLICATE` 1_003_012_003；`EDU_PARAM_ERROR` 1_003_000_000 | 新增或修改节假日，同租户同日期唯一 |
| API-145 | DELETE | `/admin-api/edu/holiday/delete?id=` | `edu:holiday:update` | id: Long | Boolean | 无业务错误码（记录不存在时幂等返回 true；参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 删除节假日（逻辑删除） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

本模块无单据状态机（配置表无 status 字段）。

## 4. 与其他模块的约束

- 字典统一走全局 `system_dict_*`（D-15），本模块不再提供字典维护页面与接口。
- 租户开通初始化接口保留登记（`API-128` 初始化 / `API-129` 状态查询），实现排期见 D-14。
