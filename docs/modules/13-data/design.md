# 13 数据中心 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

本模块不新增表。
## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-133 | GET | `/admin-api/edu/stat/overview` | `edu:stat:query` | EduStatOverviewReqVO | EduStatOverviewRespVO | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 统计总览 |
| API-134 | GET | `/admin-api/edu/stat/student-trend` | `edu:stat:query` | EduStatTrendReqVO | List<EduStatStudentTrendRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 统计学员趋势 |
| API-135 | GET | `/admin-api/edu/stat/lesson-consume` | `edu:stat:query` | EduStatTrendReqVO | List<EduStatLessonConsumeRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 统计课消统计 |
| API-136 | GET | `/admin-api/edu/stat/order-amount` | `edu:stat:query` | EduStatTrendReqVO | List<EduStatOrderAmountRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 统计订单金额统计 |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

无状态机。

## 4. 与其他模块的约束

- 本模块不新增表，全部为只读聚合；`edu:stat:finance` 是独立权限点，供财务看板使用。
