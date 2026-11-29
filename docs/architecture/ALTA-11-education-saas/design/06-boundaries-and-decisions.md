# 06 · 边界与待决策项

## 1. 本设计的范围声明

- 本票只产出**设计**，不含任何 Java 代码、SQL 执行、前端页面。
- 交付物：`docs/architecture/ALTA-11-education-saas/**` 12 篇文档 + 2 个待评审的 SQL 脚本（只写在仓库里，**未在任何数据库执行**）。
- 坐标系：一校区 = 一租户；不做租户内多校区。

## 2. 禁止改动区（实现阶段红线）

以下文件/目录实现子票**不得修改**；确需改动必须单独开票并由架构审查通过。

### 2.1 框架层（绝对禁改）

| 路径 | 原因 |
|---|---|
| `yudao-framework/**` | 上游框架 16 个子模块，改内核会在下次同步上游时冲突 |
| `yudao-dependencies/pom.xml` | 依赖版本统一管理，含私有 BOM |
| 根 `pom.xml` 的 `<dependencyManagement>` 段 | 同上 |
| `sql/mysql/ruoyi-vue-pro.sql` | 上游基线脚本，只读；新增走 `sql/mysql/edu/**` |
| `sql/mysql/quartz.sql` | 同上 |

允许的例外（需在子票里注明）：

- 根 `pom.xml` 的 `<modules>` 段：**新增** `<module>yudao-module-edu</module>` 一行（不改动既有行）。
- `yudao-server/pom.xml`：**新增** edu 依赖一段（不改动既有依赖）。
- `yudao-server/src/main/resources/application.yaml`：**新增** `yudao.edu.*` 配置段（不改既有键）。

### 2.2 既有业务模块（禁改）

| 路径 | 说明 |
|---|---|
| `yudao-module-system/**` | 用户、角色、菜单、租户、字典。需要扩展时走「读它的 api 包」或「新增 edu 自己的表」，不改它的 Service |
| `yudao-module-infra/**` | 文件、配置、定时任务、日志。同上 |

特别说明：

- **不改** `TenantServiceImpl`（建租户流程）。教育初始化用懒加载默认值或独立初始化接口实现（D2）。
- **不改** `TenantPackageServiceImpl`（套餐改菜单会重写租户角色菜单）。教育菜单通过管理端勾选套餐生效。
- **不改** `SmsCodeDO` 之类反面教材；也不新增任何 `@TenantIgnore` 的业务表。

### 2.3 既有接口（禁改契约）

- `/admin-api/system/**`、`/admin-api/infra/**` 的路径、入参、出参不得变更。
- 若 edu 需要「用户下拉」，复用 `GET /system/user/simple-list`，不改它。

### 2.4 前端仓库（不在本票范围）

- `yudao-ui-admin-vben` 的任何改动都不是本后端票的交付物。本设计只定义接口契约与菜单 `component` 路径，供前端票实现。

## 3. 允许新增区（实现阶段的作业面）

```
yudao-module-edu/**                                   全新增
sql/mysql/edu/**                                      全新增
docs/architecture/ALTA-11-education-saas/**                                           全新增
根 pom.xml                                           仅 <modules> 加一行
yudao-server/pom.xml                                 仅加 edu 依赖
yudao-server/src/main/resources/application.yaml     仅加 yudao.edu.* 段
```

## 4. 决策登记表（D1-D18）

> **全仓唯一编号来源**：PRD（`requirements/03`、`05`）、架构文档、验收矩阵里出现的 `Dxx` 一律指向本表，不得另起编号。
> 状态含义：`已定` = 本设计给出结论并已落到文档/SQL；`待决策` = 两个方案并列，**不自行拍板**，等 Jonny 或方案审查裁决。
> 评审整改记录：原 `design/06` 的 D5-D13 与 PRD 引用错位（审查意见第 2 条），本版重排为 D1-D18 并全量回填引用。

### 4.0 总览

| 编号 | 主题 | 状态 | 落点 |
|---|---|---|---|
| D1 | 线索与学员是否同表 | 待决策 | §4.1 |
| D2 | 机构(tenant)与校区(campus)口径、跨校区 | 已定（A） | §4.2 |
| D3 | 数据权限实现方式 | 已定（A） | §4.3 |
| D4 | 扣课顺序 | 已定（A，可配置） | §4.4 |
| D5 | 缺勤/请假/补课是否扣课 | 待决策（默认 A） | §4.5 |
| D6 | 余额不足处理策略 | 已定（A） | §4.6 |
| D7 | 金额存储 decimal vs 分 | 已定（A） | §4.7 |
| D8 | 单号/学员编号生成 | 已定（A+B 混合） | §4.8 |
| D9 | 排课冲突处理 | 待决策（默认 A） | §4.9 |
| D10 | 退费计算、窗口与作废 | 已定（A，窗口可配） | §4.10 |
| D11 | 点名-课消并发控制 | 已定（A 乐观锁） | §4.11 |
| D12 | 字典租户隔离 | **已定（B 租户字典表）** | §4.12 |
| D13 | 租户开通初始化 | **已定（`EduTenantInitService`）** | §4.13 |
| D14 | 导入方式 | 已定（A 同步） | §4.14 |
| D15 | 退费审批 | 待决策（默认 A 不审批） | §4.15 |
| D16 | 课时过期策略 | 已定（A 落库） | §4.16 |
| D17 | 详情页形态 | 已定（B 独立页） | §4.17 |
| D18 | 套餐到期/欠费拦截 | 待决策 | §4.18 |

### 4.1 D1 · 线索与学员是否同表（待决策）

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A（当前设计） | 同表 `edu_student`，用 `status=1 潜在` 区分 | 转化无数据搬迁；跟进/试听只需一套外键；列表可统一搜索 | 表字段混装「线索属性」与「学员属性」；线索量大时列表要带状态过滤 |
| B | `edu_lead` + `edu_student` 两表，转化时搬迁 | 语义清晰；线索可独立清理 | 转化要搬 5+ 张关联表；两套 CRUD 代码；跨表查询变复杂 |

倾向 A（参考系统也是单表）。**需要产品回答**：线索池是否需要独立报表与独立清理策略。

### 4.2 D2 · 机构(tenant)与校区(campus)口径（已定 A）

**结论：一个校区 = 一个租户。系统里不存在 `campus` 表，也不存在租户内的校区维度。**

| 概念 | 落库 | 查询过滤 |
|---|---|---|
| 机构（租户） | `system_tenant` 一行 = 一个签约机构 | 由 `TenantContextHolder` + `tenant-id` 请求头决定 |
| 校区 | **不单独建表**，等价于一个租户 | 同租户 |
| 连锁机构 | 每个校区各开一个租户 | 数据天然隔离，跨校区不可见 |

落地规则：

1. 20 张业务表**全部**有 `tenant_id`，DO 全部 `extends TenantBaseDO`；`TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`。
2. 业务代码**禁止**手写 `tenant_id` 条件（除定时任务用 `TenantUtils.execute` 显式切租户）。
3. 唯一索引一律 `(tenant_id, 业务键)` —— 同一学员编号可存在于不同租户。
4. 缓存键一律带 `edu:tenant:{tenantId}:` 前缀。
5. 定时任务（Quartz 无线程租户上下文）必须 `tenantService.getTenantList().forEach(t -> TenantUtils.execute(t.getId(), ...))`。

备选 B（`tenant_group` 总部组 + 跨租户汇总）**不做**：会触碰框架租户模型，且与「一校区=一租户」裁定冲突。若未来要做连锁总部看板，需重开本设计（影响全部表与接口），见 §6 风险。

### 4.3 D3 · 数据权限实现方式（已定 A）

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A（已定） | Service 层按 `track_user_id` / `teacher_id` 业务过滤 | 灵活；不依赖部门树；老师看自己课天然契合 | 每个查询都要记得加；容易漏 |
| B | 复用 `@DataPermission` + `DeptDataPermissionRule` | 统一拦截，不漏 | 教育机构未必有部门结构；老师「自己课」仍要业务过滤，等于两套 |

兜底规范（写进实现子票验收）：**所有列表查询必须经过 Service 的 `buildQuery(userId, scope)` 单一入口**，Controller 不得直接调 Mapper；代码扫描 `Controller` 里出现 `Mapper` 即判不合格。

### 4.4 D4 · 扣课顺序（已定 A，可配置）

默认 `expire_first`：先到期先扣（`valid_to` 升序，NULL 最后），赠课最后扣（`account.gift.deduct-last=true`）。配置项 `account.deduct.order` 可切 `purchase_first` / `gift_first`。

理由：减少过期损失，财务口径最合理。**若财务要求「先扣刚买的」，改配置即可，不改代码。**

### 4.5 D5 · 缺勤/请假/补课是否扣课（待决策，默认 A）

| 方案 | 出勤 | 缺勤 | 请假 | 补课 |
|---|---|---|---|---|
| A（默认） | 扣 | 扣 | 不扣 | 不扣 |
| B | 扣 | 不扣 | 不扣 | 不扣 |

已做成三个租户配置（`attendance.absent.deduct` / `attendance.leave.deduct` / `attendance.makeup.deduct`），默认 A。**这是产品策略不是技术选型**，需 Jonny 确认默认值。

### 4.6 D6 · 余额不足处理策略（已定 A）

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A（已定） | 允许扣成负数，账户 `remaining_lessons` 可为负；对账/工作台标记「欠课」 | 不阻塞上课；符合行业惯例（先上课后补费） | 需在页面高亮欠课 |
| B | 拦截该学员，点名失败 | 账实不为负 | 老师被卡住，实际业务会绕过系统 |
| C | 拦截整单 | 一致性强 | 一人欠费全班不能点名，不可接受 |

已定 A；账户 `status=5 冻结` 时**拒绝扣课**（`ACCOUNT_FROZEN`），这是唯一例外。

### 4.7 D7 · 金额存储（已定 A）

`decimal(12,2)` + `BigDecimal`；禁止 `double`/`float`；除法统一 `RoundingMode.HALF_UP` 保留两位；课时 `decimal(8,1)`（0.5 精度）。

与 yudao 既有表风格一致（`system_tenant_package.price` 等也是 decimal）。

### 4.8 D8 · 单号与编号生成（已定 A+B 混合）

| 编号 | 策略 |
|---|---|
| 学员编号 | Redis `INCR`，键 `edu:tenant:{tenantId}:seq:student:{yyyyMMdd}`，TTL 2 天，格式 `S+yyyyMMdd+4位` |
| 订单/收款/退费号 | `前缀 + yyyyMMddHHmmss + 4 位随机`，唯一索引兜底，冲突重试 3 次 |

Redis 已是强依赖（yudao 本身要 Redis），不新增风险；订单号不追求连续，避免热点。

### 4.9 D9 · 排课冲突处理（待决策，默认 A）

| 方案 | 老师冲突 | 教室冲突 |
|---|---|---|
| A（默认） | 硬拦截 | 警告可继续 |
| B | 硬拦截 | 硬拦截 |
| C | 警告 | 警告 |

配置项 `lesson.conflict.mode` 默认 `teacher_hard`。**需教务确认**：教室是否允许「同一教室同一时段排两节」（现实中可能是自习/合并班）。

### 4.10 D10 · 退费计算、窗口与作废（已定 A，窗口可配）

- 可退课时 = 账户剩余 − 赠课剩余（赠课不退）
- 单价 = 明细实付 / 购买课时（不含赠课），`HALF_UP` 两位
- 应退 = `min(申请金额, 可退课时 × 单价, 已收 − 已退)`
- 窗口：`refund.max-days` 默认 0（不限）
- 作废：**不存在「作废」独立动作**。错误收款通过退费冲正（写 `type=5` 负流水），历史流水不可删改

### 4.11 D11 · 点名-课消并发控制（已定 A）

账户 `version` 乐观锁 + 重试 3 次，失败返回 `EDU_CONCURRENT_CONFLICT`。理由：一个班 30 人是 30 个不同账户，冲突只发生在同一学员多终端同时点名，概率极低；悲观锁会在上课高峰排队。

### 4.12 D12 · 字典租户隔离（已定 B —— 审查整改项）

**结论：教育域字典不再写全局 `system_dict_*`，改为租户表 `edu_dict_type` + `edu_dict_data`（均带 `tenant_id`）。**

| 方案 | 做法 | 取舍 |
|---|---|---|
| A | 复用全局 `system_dict_*` | 零开发，但 A 校新增的「地推」会出现在 B 校下拉 → **违背机构级配置隔离，不可接受** |
| B（已定） | 自建 `edu_dict_type` / `edu_dict_data`，带 `tenant_id` + 租户内唯一键 | 多两张表 + 一个字典管理页；换来真正的租户隔离 |

落地：

- 表结构见 `design/sql/V1__edu_schema.sql` 第 21、22 张表；租户内唯一键 `(tenant_id, type)` / `(tenant_id, dict_type, value)`。
- 8 个字典类型与 54 条默认项由 `EduTenantInitService` 在开通时复制（见 D13），种子脚本 `V3__edu_dict_seed.sql` 改为租户模板。
- `system_dict_*` 仍用于平台级枚举（如系统状态），教育业务**不读**它。
- 缓存键 `edu:tenant:{tenantId}:dict:{type}`，字典变更时删除。

### 4.13 D13 · 租户开通初始化（已定 —— 审查整改项）

**结论：新增 `EduTenantInitService#init(Long tenantId)`，幂等，由开通流程调用；不修改 `TenantServiceImpl`。**

四步（同一事务，可重复执行）：

1. **角色**：创建 5 个教育角色（`edu_principal` / `edu_consultant` / `edu_academic` / `edu_teacher` / `edu_finance`），已存在跳过。
2. **角色授权**：按 `design/04-permissions-and-menu.md` §3 矩阵，为每个角色写 `system_role_menu`。
3. **租户配置**：写 17 项 `edu_tenant_config` 默认值（等价 `V4__edu_config_seed.sql`，`ON DUPLICATE` 不覆盖）。
4. **字典**：复制 8 个字典类型 + 54 条字典项到 `edu_dict_type` / `edu_dict_data`。

挂载方式（二选一，实现子票定）：

- A：`TenantServiceImpl` 建租户后发 Spring 事件 `TenantCreatedEvent`，edu 模块 `@EventListener` 接收 —— **推荐**，零侵入；
- B：管理端「开通教育能力」按钮显式调用。

验收：`POST /admin-api/edu/tenant/init`（权限 `edu:config:update`）重复执行 3 次，角色数、配置数、字典数不翻倍；新租户管理员登录后 `/edu` 菜单可见。详见 `design/07-tenant-provisioning.md`。

### 4.14 D14 · 导入方式（已定 A）

同步导入，单次上限 5000 行，逐行校验，返回「成功 N / 失败 M + 行号原因」；全量通过才入库（部分成功需显式开关 `import.partial=true`）。若实测 > 60s 再改异步（遗留观察项）。

### 4.15 D15 · 退费审批（待决策，默认 A）

| 方案 | 做法 | 取舍 |
|---|---|---|
| A（默认） | 不审批（`refund.need-approve=false`），`edu:refund:create` 即可执行 | 流程短；无风控 |
| B | 走 yudao BPM | 有留痕；但 **BPM 模块未启用**，启用成本高 |

状态机已预留 `0 待确认 → 1 已退款` 分支，打开开关即生效。

### 4.16 D16 · 课时过期策略（已定 A）

定时任务 `eduLessonExpireJob`（每日 02:00）把 `valid_to < today AND remaining > 0` 的账户写 `type=6` 负流水并置 `status=3 已过期`。**落库，不靠查询计算**（对账需要期初/期末快照）。过期前 7 天站内提醒为 P1。

### 4.17 D17 · 详情页形态（已定 B）

独立路由页 `edu/student/detail/:id`（隐藏菜单 30290），可分享、可多标签。

### 4.18 D18 · 套餐到期/欠费拦截（待决策）

| 方案 | 做法 | 取舍 |
|---|---|---|
| A | 只读可登录，所有写接口 403 | 友好；但要区分「读」接口白名单 |
| B | 完全禁止登录 | 简单；客户无法导出数据，易投诉 |

倾向 A，需与商务确认到期宽限期（默认 7 天）。

## 5. 与既有系统的冲突点（需评审确认）

| # | 冲突 | 影响 | 建议 |
|---|---|---|---|
| 1 | `system_menu` 是全局表，教育菜单一旦插入，所有租户共享定义 | 若某租户不需要某子菜单，只能靠套餐裁剪 | 菜单粒度按模块划分，套餐按机构类型勾选 |
| 2 | 菜单种子 311 个死链（上游遗留） | 超管登录白屏，可能掩盖 edu 菜单 | 本设计不解决，但 edu 菜单插入前应先清理或至少验证 edu 路由可跳转 |
| 3 | 全局字典无法按租户隔离 | 见 D9 | 若选 B 需新增表 |
| 4 | `TenantServiceImpl` 建租户无业务初始化 | 新租户开通后 edu 模块无默认配置、无角色 | 用懒加载默认值兜底；角色需手工建或后续补 SPI |
| 5 | 后端 CI 跳过测试（`maven.yml:40`） | 实现阶段的单测不会在 CI 跑 | 子票验收必须本地跑测试并贴输出 |

## 6. 交付边界小结

- 本轮**没有**任何可运行代码，评审时不要期待「跑起来看效果」。
- SQL 脚本是**待评审产物**，未在任何库执行；执行需要单独确认。
- 前端页面、菜单数据插入、角色创建都属于后续子票。
