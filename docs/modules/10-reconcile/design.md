# 10 课时对账 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-22 `edu_reconcile_batch`

- 说明：对账批次
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ReconcileBatchDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `period` | `char(7)` | NO | `NULL` | 月份 yyyy-MM |
| `status` | `tinyint` | NO | `0` | 状态：0已生成 1已确认 2已锁定 |
| `account_count` | `int` | NO | `0` | 账户数 |
| `diff_count` | `int` | NO | `0` | 差异账户数 |
| `balance_lessons` | `decimal(12,1)` | NO | `0.0` | 期末余额合计 |
| `generated_time` | `datetime` | YES | `NULL` | 生成时间 |
| `confirmed_by` | `bigint` | YES | `NULL` | 确认人 |
| `confirmed_time` | `datetime` | YES | `NULL` | 确认时间 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_period` | `tenant_id`, `period` |

### TBL-23 `edu_reconcile_snapshot`

- 说明：对账快照
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ReconcileSnapshotDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `period` | `char(7)` | NO | `NULL` | 月份 yyyy-MM |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `student_course_id` | `bigint` | NO | `NULL` | 课时账户编号 |
| `begin_lessons` | `decimal(8,1)` | NO | `0.0` | 期初课时 |
| `end_lessons` | `decimal(8,1)` | NO | `0.0` | 期末课时 |
| `purchased` | `decimal(8,1)` | NO | `0.0` | 当月购买 |
| `gifted` | `decimal(8,1)` | NO | `0.0` | 当月赠送 |
| `consumed` | `decimal(8,1)` | NO | `0.0` | 当月消耗 |
| `refunded` | `decimal(8,1)` | NO | `0.0` | 当月退费 |
| `expired` | `decimal(8,1)` | NO | `0.0` | 当月过期 |
| `diff_lessons` | `decimal(8,1)` | NO | `0.0` | 差额 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_period_account` | `tenant_id`, `period`, `student_course_id` |
| 普通 | `idx_tenant_period` | `tenant_id`, `period` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-119 | POST | `/admin-api/edu/reconcile/generate` | `edu:reconcile:generate` | period: String | EduReconcileBatchRespVO | `EDU_PARAM_ERROR` 1_003_000_000 | 生成批次（按月，幂等：已有同 period 批次直接返回） |
| API-120 | GET | `/admin-api/edu/reconcile/page` | `edu:reconcile:query` | EduReconcileBatchPageReqVO | PageResult<EduReconcileBatchRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 对账分页查询 |
| API-121 | GET | `/admin-api/edu/reconcile/get?period=` | `edu:reconcile:query` | period: String | EduReconcileBatchRespVO | `RECONCILE_NOT_EXISTS` 1_003_011_000 | 对账查询详情 |
| API-122 | GET | `/admin-api/edu/reconcile/snapshot-page?period=` | `edu:reconcile:query` | period: String | PageResult<EduReconcileSnapshotRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 对账snapshot-page |
| API-123 | PUT | `/admin-api/edu/reconcile/confirm?period=` | `edu:reconcile:confirm` | period: String | Boolean | `RECONCILE_NOT_EXISTS` 1_003_011_000；`EDU_PARAM_ERROR` 1_003_000_000 | 对账确认 |
| API-124 | PUT | `/admin-api/edu/reconcile/lock?period=` | `edu:reconcile:lock` | period: String | Boolean | `RECONCILE_NOT_EXISTS` 1_003_011_000；`EDU_PARAM_ERROR` 1_003_000_000 | 对账锁定 |
| API-125 | GET | `/admin-api/edu/reconcile/export?period=` | `edu:reconcile:export` | EduReconcileBatchPageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | 对账导出 |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 对账批次 `edu_reconcile_batch.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 草稿 | 1 | 锁定 |
| 1 | 已锁定 | 2 / 0 | 确认 / 解锁（仅平台运维） |
| 2 | 已确认 | — | 终态 |

## 4. 与其他模块的约束

- 快照批量写入，`reconcile-batch-size` 默认 500。
