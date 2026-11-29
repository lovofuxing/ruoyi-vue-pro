# 01 · 架构设计

## 1. 总体结构

```mermaid
flowchart TB
  subgraph FE["前端 yudao-ui-admin-vben（另一仓库，本票不改）"]
    V["apps/web-antd/src/views/edu/**"]
  end
  subgraph BE["后端 ruoyi-vue-pro（本票交付设计）"]
    S["yudao-server<br/>启动、装配"]
    E["yudao-module-edu（新建）<br/>controller / service / dal / enums / job"]
    SY["yudao-module-system<br/>用户、角色、菜单、租户、字典"]
    IN["yudao-module-infra<br/>文件、配置、定时任务、日志"]
    FW["yudao-framework<br/>common / mybatis / tenant / security / web / excel / job / redis"]
  end
  DB[("MySQL 8.0<br/>ruoyi-vue-pro + edu_*")]
  RD[("Redis 7<br/>缓存、会话、幂等键")]

  V -->|"/admin-api/edu/**"| E
  E --> FW
  E --> SY
  E --> IN
  S --> E
  FW --> DB
  FW --> RD
```

## 2. 模块与包结构

```
yudao-module-edu/
├── pom.xml
└── src/main/java/cn/iocoder/yudao/module/edu/
    ├── api/                      # 对外暴露给其他模块的 API（本阶段仅预留）
    ├── controller/
    │   ├── admin/
    │   │   ├── student/          # StudentController, StudentGuardianController
    │   │   ├── followup/
    │   │   ├── trial/
    │   │   ├── teacher/
    │   │   ├── course/
    │   │   ├── clazz/            # class 是关键字，包名用 clazz
    │   │   ├── lesson/
    │   │   ├── attendance/
    │   │   ├── account/          # 课时账户与流水
    │   │   ├── order/
    │   │   ├── payment/
    │   │   ├── refund/
    │   │   ├── reconcile/
    │   │   ├── config/
    │   │   └── stat/             # 工作台/数据看板
    │   └── vo/                   # 按上面子包再分页/保存/响应 VO
    ├── convert/                  # MapStruct 转换
    ├── dal/
    │   ├── dataobject/
    │   └── mysql/                # Mapper 接口
    ├── enums/                    # 状态、类型枚举 + ErrorCodeConstants
    ├── framework/                # 模块内配置（如 edu 专用线程池、job）
    ├── job/                      # 过期、回收、对账定时任务
    ├── service/                  # 接口 + impl
    └── util/                     # 单号生成、金额/课时计算
```

约定：

- 一实体一 Controller（聚合型页面可用一个 Controller 承载多实体，如 StudentController 内含监护人子资源）。
- Service 层接口 + `impl`，事务边界在 `impl`，`@Transactional(rollbackFor = Exception.class)`。
- 禁止 Controller 直接调 Mapper。
- 模块内不新建 `-api` / `-server` 子模块（本 fork 是扁平结构）。

## 3. 分层职责与依赖方向

```
controller → service → dal(mapper) → MySQL
                ↓
        framework(tenant/mybatis/security) / system api / infra api
```

- 只允许向下依赖；`dal` 不感知 `controller`。
- 跨模块依赖走对方 `api` 包（如取用户昵称走 `AdminUserApi`），不直接查对方表。
- 本阶段不需要调用其他业务模块；用户/部门信息走 system 的 API。

## 4. 关键技术选型

| 关注点 | 选型 | 理由 |
|---|---|---|
| 持久层 | MyBatis-Plus（框架既有） | 与 yudao 一致，`BaseMapperX` 提供分页/`LambdaQueryWrapperX` |
| 多租户 | `TenantLineInnerInterceptor` 自动注入 | 零侵入，DO 继承 `TenantBaseDO` 即生效 |
| 权限 | `@PreAuthorize("@ss.hasPermission('...')")` | 框架既有 RBAC |
| 数据权限 | 首发**不用** `@DataPermission` | 教育场景按「跟进人」而非部门过滤，见 D-03 |
| 参数校验 | Jakarta Validation + `@Valid` | 框架既有全局异常处理 |
| 对象转换 | MapStruct | 框架既有 |
| 幂等 | Redis SETNX + 库表唯一索引双保险 | 订单/收款/点名均需 |
| 定时任务 | `infra_job`（Quartz） | 框架既有，`local` 档关闭不影响 |
| 导出 | `EasyExcel`（`ExcelUtils`） | 框架既有 |
| 缓存 | Redis，键带租户前缀 | 避免跨租户串数据 |
| 金额/课时 | `BigDecimal` + `decimal(12,2)` / `decimal(8,1)` | 禁止 double |

## 5. 事务与一致性

| 场景 | 边界 | 策略 |
|---|---|---|
| 建订单 | `OrderServiceImpl#createOrder` | 单事务：订单 + 明细 |
| 收款 | `PaymentServiceImpl#createPayment` | 单事务：收款 + 订单金额重算 +（收满时）账户与流水 |
| 点名扣课 | `AttendanceServiceImpl#check` | 单事务：点名行 + 流水 + 账户缓存；账户行 `SELECT ... FOR UPDATE` 或乐观锁 `version` |
| 撤销点名 | 同上 | 单事务：原流水置撤销 + 反向流水 + 缓存回补 |
| 退费 | `RefundServiceImpl#createRefund` | 单事务：退费单 + 负流水 + 账户 + 订单状态 |
| 对账 | `ReconcileServiceImpl#generate` | 分批提交（每 500 账户一事务），避免长事务 |

并发控制：课时账户用**乐观锁**（`version` 字段 + `update ... where version = ?`），失败重试 3 次后报「操作过于频繁」；同一账户高频点名场景可升级为悲观锁（D-11 再评）。

## 6. 缓存设计

| 键 | 内容 | 失效 |
|---|---|---|
| `edu:tenant:{tenantId}:config` | 教育配置 Map | 配置保存时删除 |
| `edu:tenant:{tenantId}:course:list` | 启用课程列表 | 课程增删改时删除 |
| `edu:tenant:{tenantId}:dict:{type}` | 字典（复用 system 缓存） | 字典变更时删除 |
| `edu:idem:{tenantId}:{biz}:{token}` | 幂等标记，TTL 24h | 自然过期 |

**所有键必须带 `tenantId`**：`ignore-caches` 只对全局缓存生效，业务缓存自行加前缀，避免跨租户读到别人的课程。

## 7. 编号生成

- 学员编号：`S + yyyyMMdd + 4 位序列`（Redis `INCR`，按 `tenantId + 日期` 分键，TTL 2 天）。
- 订单/收款/退费号：`前缀 + yyyyMMddHHmmss + 4 位随机`，前缀 `DD`/`SK`/`TK`；唯一索引兜底，冲突重试 3 次。
- 详见 D-08（是否改为纯序列）。

## 8. 与框架的集成点

| 集成点 | 做法 |
|---|---|
| 启动装配 | 根 `pom.xml` 加 `<module>yudao-module-edu</module>`；`yudao-server/pom.xml` 加依赖 |
| 错误码 | 新建 `edu/enums/ErrorCodeConstants.java`，段 `1_003_*` |
| 权限 | 权限点写入 `system_menu.permission`，由种子 SQL 插入 |
| 租户开通 | 首发**不改** `TenantServiceImpl`、不新增 `TenantCreatedEvent`；教育初始化走显式接口 `API-123 POST /edu/tenant/init` + 每日补偿任务（见 D-13 与 `design/07-tenant-provisioning.md` §2.1） |
| 操作日志 | 复用 `@LogRecord`/infra 的 API 日志；关键写操作加 `@ApiAccessLog` |
| 文件 | 头像/附件走 `infra_file`，前端直传 + 回传 URL |

## 9. 部署形态

- 单体，与 system/infra 同一进程；不引入新中间件。
- 数据库仍是单库单 schema，租户靠 `tenant_id` 列隔离（与 yudao 一致，不做分库）。
- 新增表 22 张（`TBL-01` – `TBL-22`），全部 InnoDB / utf8mb4。

## 9.1 机构（tenant）与校区（campus）

本产品**不设校区维度**：一个校区 = 一个租户（`system_tenant` 一行），业务表不带 `campus_id`。

| 关注点 | 做法 |
|---|---|
| 隔离机制 | `TenantLineInnerInterceptor` 对 22 张教育表自动追加 `tenant_id = ?`；`ignore-tables` 保持为空 |
| DO 基类 | 全部 `extends TenantBaseDO`，包括字典表 `edu_dict_type` / `edu_dict_data` |
| 索引 | 唯一索引一律 `(tenant_id, 业务键)`，保证同库多租户下不互相顶撞 |
| 缓存 | 键前缀 `edu:tenant:{tenantId}:`；`@Cacheable` 的 key 必须显式带租户 |
| 异步/定时 | `TenantUtils.execute(tenantId, () -> ...)`；`@TenantJob` 逐租户触发；**禁止**在 Job 里用无上下文的 Mapper |
| 开通 | `EduTenantInitService#init(tenantId)` 幂等补齐角色/授权/配置/字典，见 `07-tenant-provisioning.md` |
| 跨校区 | 首发不做。转校 = 退费 + 重新报名；集团报表需另立跨租户查询设计（D-02） |

**为什么不做租户内校区**：多一层维度会让每条 SQL、每个唯一索引、每个统计口径都多一个过滤条件，而首发客户（单体培训机构）没有这个诉求。真要支持连锁，也应升级为「集团租户 + 多校区」的独立设计，而不是在现有表上加 `campus_id`。

## 10. 演进预留

- 若未来要「跨校区」：不新建租户内校区表，而是引入 `tenant_group`（总部组），详见 D-02 方案 B。
- 若未来要独立部署到多实例：点名幂等依赖唯一索引而非 JVM 锁，已满足。
- 若数据量超过单表千万：课消流水按月归档（预留 `occurred_time` 索引）。
