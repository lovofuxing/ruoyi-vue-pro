# 多租户与校区口径（tenant / campus）

## 1. 结论

**一个校区 = 一个租户**（D-02）。系统里不存在 `campus` 表，也不存在 `campus_id` 字段；机构开第二个校区时，平台新开一个租户，两个租户之间数据完全隔离。

## 2. 落库

| 层面 | 做法 |
|---|---|
| 表 | 29 张业务表全部含 `tenant_id` bigint NOT NULL DEFAULT 0 |
| DO | 全部继承 `TenantBaseDO`，禁止继承 `BaseDO`；不写 `@TenantIgnore` |
| 唯一键 | 一律 `(tenant_id, 业务键)` 前缀，例如 `uk_tenant_student_course(tenant_id, student_id, course_id)` |
| 普通索引 | 一律 `(tenant_id, ...)` 前缀，保证租户内查询走索引 |
| 校区字段 | 无。所有模块 `design.md` 第 1 节均写明「校区字段：无（一校区 = 一个租户）」 |

## 3. 查询过滤

| 机制 | 说明 |
|---|---|
| `TenantLineInnerInterceptor` | 自动给 SQL 追加 `tenant_id = ?`，业务代码不手写租户条件 |
| 租户来源 | 请求头 `tenant-id`；登录后由框架解析，接口出入参不出现 `tenantId` |
| 上下文忽略 | 只有框架级忽略（如登录前查租户列表），业务模块不得使用 |
| 跨租户访问 | 查询他租户 id 返回「不存在」，不返回 403，避免泄露数据存在性（C-04） |

## 4. 缓存与异步

- 缓存键统一 `edu:tenant:{tenantId}:<业务>:<key>`，禁止全局键。
- 定时任务（课时过期、线索回收、对账、初始化补偿）逐租户执行，`TenantUtils.execute(tenantId, ...)` 包裹。

## 5. 开通与套餐

- 开通初始化：`API-128 POST /edu/tenant/init`，写 5 个角色、角色-菜单授权、28 项配置；菜单与字典是全局数据不复制。
- 菜单可见范围由套餐 `system_tenant_package.menu_ids` 裁剪；本设计不改套餐、不改 `TenantPackageServiceImpl`。
- 套餐到期：宽限 7 天后只读（写接口返回 `TENANT_EXPIRED_READONLY` 1_003_000_005），导出与查询不受限。

## 6. 为什么不做租户内校区

1. 参考系统的「跨校管理」是独立一级模块，属首发不做范围。
2. 租户内多校区会让 29 张表全部增加 `campus_id`，唯一键、索引、权限、报表都要加一维，改动量超过本期全部设计。
3. 一校区一租户可用现有套餐、到期、授权能力直接售卖，不需要新模型。
4. 若未来要做集团多校区，新增 `tenant_group` 并把 `tenant_id` 聚合即可，不动业务表。
