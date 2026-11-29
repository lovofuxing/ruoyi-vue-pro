# 06 · 边界与设计决策（D-01 – D-18）

## 1. 本设计的范围声明

- 本票只产出**设计**，不含任何 Java 代码、SQL 执行、前端页面。
- 交付物：`docs/architecture/ALTA-11-education-saas/**` 17 篇 Markdown（1 篇总览 `README.md` + 6 篇 PRD + 10 篇设计）+ 4 个待评审的 SQL 脚本（只写在仓库里，**未在任何数据库执行**）。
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

- **不改** `TenantServiceImpl`（建租户流程），因此**也不新增 `TenantCreatedEvent`**。教育初始化走独立的幂等接口 `POST /edu/tenant/init`（`API-123`）+ 每日补偿任务，见 `design/07-tenant-provisioning.md` §2.1。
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

## 4. 决策登记表（D-01 – D-18）

> **全仓唯一编号来源**：PRD（`requirements/03`、`05`）、架构文档、验收矩阵里出现的 `D-xx` 一律指向本表，不得另起编号。
> 状态含义：`已定` = 已给出结论并落到文档/SQL；`待决策` = 两方案并列、**不自行拍板**。当前 **18 项全部已定**，其中 D-01 / D-05 / D-09 / D-15 / D-18 由 Jonny 于 2026-11-29 裁决（见票内「验收裁决」）。
> 每条格式固定：**选了哪个、不选哪个、理由**。

### 4.0 总览

| 编号 | 主题 | 状态 | 裁决 | 落点 |
|---|---|---|---|---|
| D-01 | 线索与学员是否同表 | 已定 | A 同表 | §4.1 |
| D-02 | 机构(tenant)与校区(campus)口径、跨校区 | 已定 | A 一校区=一租户 | §4.2 |
| D-03 | 数据权限实现方式 | 已定 | A Service 过滤 | §4.3 |
| D-04 | 扣课顺序 | 已定 | A `expire_first`（可配） | §4.4 |
| D-05 | 缺勤/请假/补课是否扣课 | 已定 | A 缺勤扣、请假不扣、补课不扣 | §4.5 |
| D-06 | 余额不足处理策略 | 已定 | A 允许负库存 | §4.6 |
| D-07 | 金额存储 decimal vs 分 | 已定 | A `decimal(12,2)` | §4.7 |
| D-08 | 单号/学员编号生成 | 已定 | A+B 混合 | §4.8 |
| D-09 | 排课冲突处理 | 已定 | C 只警告（`all_warn`） | §4.9 |
| D-10 | 退费计算、窗口与作废 | 已定 | A 窗口可配 | §4.10 |
| D-11 | 点名-课消并发控制 | 已定 | A 乐观锁 | §4.11 |
| D-12 | 字典租户隔离 | 已定 | B 租户字典表 | §4.12 |
| D-13 | 租户开通初始化 | 已定 | `EduTenantInitService`（本轮只登记） | §4.13 |
| D-14 | 导入方式 | 已定 | A 同步 | §4.14 |
| D-15 | 退费审批 | 已定 | A 配置项驱动，默认不审批 | §4.15 |
| D-16 | 课时过期策略 | 已定 | A 落库 | §4.16 |
| D-17 | 详情页形态 | 已定 | B 独立页 | §4.17 |
| D-18 | 套餐到期/欠费拦截 | 已定 | A 只读 + 宽限 7 天 | §4.18 |

### 4.1 D-01 · 线索与学员是否同表（已定 A）

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A（已定） | 同表 `edu_student`，`status=1 潜在` 即线索 | 转化无数据搬迁；跟进/试听/订单共用一套外键；列表统一搜索 | 表字段混装线索属性与学员属性；线索量大时列表要带 `status` 过滤 |
| B | `edu_lead` + `edu_student` 两表，转化时搬迁 | 语义清晰；线索可独立清理 | 转化要搬 5 张以上关联表；两套 CRUD；跨表查询复杂 |

**结论：选 A，不选 B。** 理由：参考系统同样单表；线索转学员是高频动作，搬迁在任何一步失败都会留下半套数据；单表用 `status` 区分即可满足公有池与线索报表。

落地：公有池口径 `track_user_id IS NULL AND status = 1`；线索回收天数配置键 `student.recycle.days`（默认 15）。

### 4.2 D-02 · 机构(tenant)与校区(campus)口径（已定 A）

**结论：一个校区 = 一个租户。系统里不存在 `campus` 表，也不存在租户内的校区维度。**

| 概念 | 落库 | 查询过滤 |
|---|---|---|
| 机构（租户） | `system_tenant` 一行 = 一个签约机构 | 由 `TenantContextHolder` + `tenant-id` 请求头决定 |
| 校区 | **不单独建表**，等价于一个租户 | 同租户 |
| 连锁机构 | 每个校区各开一个租户 | 数据天然隔离，跨校区不可见 |

落地规则：

1. 22 张业务表**全部**有 `tenant_id`，DO 全部 `extends TenantBaseDO`；`TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`。
2. 业务代码**禁止**手写 `tenant_id` 条件（除定时任务用 `TenantUtils.execute` 显式切租户）。
3. 唯一索引一律 `(tenant_id, 业务键)` —— 同一学员编号可存在于不同租户。
4. 缓存键一律带 `edu:tenant:{tenantId}:` 前缀。
5. 定时任务（Quartz 无线程租户上下文）必须 `tenantService.getTenantList().forEach(t -> TenantUtils.execute(t.getId(), ...))`。

备选 B（`tenant_group` 总部组 + 跨租户汇总）**不做**：会触碰框架租户模型，且与「一校区=一租户」裁定冲突。若未来要做连锁总部看板，需重开本设计（影响全部表与接口）；相关风险登记见 `design/11-risks.md` `RISK-06`。

### 4.3 D-03 · 数据权限实现方式（已定 A）

> **结论**：选了 A（Service 层 `buildQuery(userId, scope)` 统一过滤），不选 B（`@DataPermission` + 部门树）。理由：教育机构没有稳定的部门树，老师「只看自己课」在部门维度表达不出来，用 B 还要再叠一层业务过滤，等于两套机制；A 的漏加风险由「Controller 不得直接调 Mapper」的代码扫描兜住。

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A（已定） | Service 层按 `track_user_id` / `teacher_id` 业务过滤 | 灵活；不依赖部门树；老师看自己课天然契合 | 每个查询都要记得加；容易漏 |
| B | 复用 `@DataPermission` + `DeptDataPermissionRule` | 统一拦截，不漏 | 教育机构未必有部门结构；老师「自己课」仍要业务过滤，等于两套 |

兜底规范（写进实现子票验收）：**所有列表查询必须经过 Service 的 `buildQuery(userId, scope)` 单一入口**，Controller 不得直接调 Mapper；代码扫描 `Controller` 里出现 `Mapper` 即判不合格。

### 4.4 D-04 · 扣课顺序（已定 A，可配置）

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A（已定） | 三步判定链：① `account.gift.deduct-last=true` 时赠课整批排最后；② 其余批次按 `account.deduct.order`（`expire_first` = `valid_to` 升序、NULL 最后 / `purchase_first` = 入账时间升序）；③ 同批次内先进先出 | 规则唯一、可判定、可配置；赠课与到期两个诉求不打架 | 实现要按批次而不是按账户整体算 |
| B（不选） | 单开关 `account.deduct.order` 含 `expire_first` / `purchase_first` / `gift_first` 三值 | 配置项少一个 | 与赠课开关同时存在时给出相反答案（赠课到期更早时会先扣赠课），课消批次不可预期 |

> **结论**：选了 A，不选 B。理由：两个开关同时存在必须有唯一优先级，否则同一租户两次扣课可能扣不同批次；`gift_first` 因此废弃，配置校验拒绝该值（`EDU_PARAM_ERROR` 1_003_000_000）。

判定链的唯一书面定义在 `requirements/03-functional-spec.md` §7.5（`FR-03`），本文不复述细节。示例：赠课 2026-12 到期、购买 2027-12 到期，默认配置下先扣购买批次。

### 4.5 D-05 · 缺勤/请假/补课是否扣课（已定 A）

| 方案 | 出勤 | 缺勤 | 请假 | 补课 |
|---|---|---|---|---|
| A（已定） | 扣 | 扣 | 不扣 | 不扣 |
| B | 扣 | 不扣 | 不扣 | 不扣 |

**结论：选 A，不选 B。** 理由：机构按「占用课时」结算，学员缺勤老师仍在场，课时照扣是行业通行口径；请假属提前告知（家长与机构另行约定补课），不扣；补课本身是抵扣已扣课时，不再扣。

落地：三个租户配置 `attendance.absent.deduct`（默认 `true`）/ `attendance.leave.deduct`（默认 `false`）/ `attendance.makeup.deduct`（默认 `false`），租户可在【教育设置 → 扣课与账户】改。

### 4.6 D-06 · 余额不足处理策略（已定 A）

> **结论**：选了 A（允许扣成负数，账户 `remaining_lessons` 可为负，页面标「欠课」），不选 B（拦截该学员点名）、不选 C（拦截整单）。理由：上课现场不能被系统卡住，真实业务会绕过系统记在纸上，账更难对；B/C 会把一人欠费放大成全班不能点名。唯一例外是账户 `status=5 冻结` 时拒扣（`ACCOUNT_FROZEN`）。

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A（已定） | 允许扣成负数，账户 `remaining_lessons` 可为负；对账/工作台标记「欠课」 | 不阻塞上课；符合行业惯例（先上课后补费） | 需在页面高亮欠课 |
| B | 拦截该学员，点名失败 | 账实不为负 | 老师被卡住，实际业务会绕过系统 |
| C | 拦截整单 | 一致性强 | 一人欠费全班不能点名，不可接受 |

已定 A；账户 `status=5 冻结` 时**拒绝扣课**（`ACCOUNT_FROZEN`），这是唯一例外。

### 4.7 D-07 · 金额存储（已定 A）

> **结论**：选了 A（金额 `decimal(12,2)` + `BigDecimal`，课时 `decimal(8,1)`），不选 B（以「分」为单位存整数）。理由：与 yudao 既有金额列（如 `system_tenant_package.price`）同风格，报表与导出不需要除 100；整数分只在超高并发计数场景有优势，本系统写量不构成瓶颈。

`decimal(12,2)` + `BigDecimal`；禁止 `double`/`float`；除法统一 `RoundingMode.HALF_UP` 保留两位；课时 `decimal(8,1)`（0.5 精度）。

与 yudao 既有表风格一致（`system_tenant_package.price` 等也是 decimal）。

### 4.8 D-08 · 单号与编号生成（已定 A+B 混合）

> **结论**：选了 A+B 混合（学员编号走 Redis `INCR` 保证租户内连续；订单/收款/退费号走「前缀+时间戳+4 位随机」+ 唯一索引兜底），不选纯序列（单表自增会成为写热点、且跨租户共用一条序列会泄露他校单量）。理由：编号连续只对学员编号有意义，单据号不要求连续。

| 编号 | 策略 |
|---|---|
| 学员编号 | Redis `INCR`，键 `edu:tenant:{tenantId}:seq:student:{yyyyMMdd}`，TTL 2 天，格式 `S+yyyyMMdd+4位` |
| 订单/收款/退费号 | `前缀 + yyyyMMddHHmmss + 4 位随机`，唯一索引兜底，冲突重试 3 次 |

Redis 已是强依赖（yudao 本身要 Redis），不新增风险；订单号不追求连续，避免热点。

### 4.9 D-09 · 排课冲突处理（已定 C）

| 方案 | 老师冲突 | 教室冲突 |
|---|---|---|
| A | 硬拦截 | 警告可继续 |
| B | 硬拦截 | 硬拦截 |
| C（已定） | 警告 | 警告 |

**结论：选 C，不选 A/B。** 理由：Jonny 裁决「只警告、可以继续」——现实中存在合班、代课、临时调课，硬拦截会把机构逼到系统外排课；冲突提示保留，由教务自行判断。

落地：`lesson.conflict.mode` 默认值由 `teacher_hard` 改为 **`all_warn`**；三档枚举（`teacher_hard` / `all_hard` / `all_warn`）保留，租户可改回；保存接口在接受冲突时返回 `conflictWarnings` 数组，不阻断。

### 4.10 D-10 · 退费计算、窗口与作废（已定 A，窗口可配）

> **结论**：选了 A（可退课时 = 剩余 − 赠课剩余；应退 = `min(申请金额, 可退课时 × 单价, 已收 − 已退)`；退款写 `type=5` 负流水冲正），不选 B（直接改账户余额、删除原收款记录）。理由：历史流水不可删改才能对账；窗口 `refund.max-days` 默认 90 天（`0` = 不限）交给租户配置。

- 可退课时 = 账户剩余 − 赠课剩余（赠课不退）
- 单价 = 明细实付 / 购买课时（不含赠课），`HALF_UP` 两位
- 应退 = `min(申请金额, 可退课时 × 单价, 已收 − 已退)`
- 窗口：`refund.max-days` 默认 90 天（`0` = 不限），超期走线下特批
- 作废：**不存在「作废」独立动作**。错误收款通过退费冲正（写 `type=5` 负流水），历史流水不可删改

### 4.11 D-11 · 点名-课消并发控制（已定 A）

> **结论**：选了 A（账户 `version` 乐观锁 + 重试 3 次），不选 B（`SELECT ... FOR UPDATE` 悲观锁）。

账户 `version` 乐观锁 + 重试 3 次，失败返回 `EDU_CONCURRENT_CONFLICT`。理由：一个班 30 人是 30 个不同账户，冲突只发生在同一学员多终端同时点名，概率极低；悲观锁会在上课高峰排队。

### 4.12 D-12 · 字典租户隔离（已定 B —— 审查整改项）

> **结论**：选了 B（自建租户表 `edu_dict_type` / `edu_dict_data`），不选 A（复用全局 `system_dict_*`）。

| 方案 | 做法 | 取舍 |
|---|---|---|
| A | 复用全局 `system_dict_*` | 零开发，但 A 校新增的「地推」会出现在 B 校下拉 → **违背机构级配置隔离，不可接受** |
| B（已定） | 自建 `edu_dict_type` / `edu_dict_data`，带 `tenant_id` + 租户内唯一键 | 多两张表 + 一个字典管理页；换来真正的租户隔离 |

落地：

- 表结构见 `design/sql/V1__edu_schema.sql` 第 21、22 张表；租户内唯一键 `(tenant_id, type)` / `(tenant_id, dict_type, value)`。
- 8 个字典类型与 54 条默认项由 `EduTenantInitService` 在开通时复制（见 D-13），种子脚本 `V3__edu_dict_seed.sql` 改为租户模板。
- `system_dict_*` 仍用于平台级枚举（如系统状态），教育业务**不读**它。
- 缓存键 `edu:tenant:{tenantId}:dict:{type}`，字典变更时删除。

### 4.13 D-13 · 租户开通初始化（已定 —— 审查整改项）

> **结论**：选了 A（新增 `EduTenantInitService#init(Long tenantId)`，由显式接口 `API-123 POST /edu/tenant/init` 触发，另有每日补偿任务），不选 B（在 `TenantServiceImpl#createTenant` 里直接调用或发 `TenantCreatedEvent`）。理由：B 要改 system 模块的既有 Service 与方法签名，落在 `design/06` §2.2 禁改区；A 用 edu 自己的幂等接口 + 补偿任务覆盖「忘记初始化」，不动框架一行。

四步（同一事务，可重复执行）：

1. **角色**：创建 5 个教育角色（`edu_principal` / `edu_consultant` / `edu_academic` / `edu_teacher` / `edu_finance`），已存在跳过。
2. **角色授权**：按 `design/04-permissions-and-menu.md` §3 矩阵，为每个角色写 `system_role_menu`。
3. **租户配置**：写 17 项 `edu_tenant_config` 默认值（等价 `V4__edu_config_seed.sql`，`ON DUPLICATE` 不覆盖）。
4. **字典**：复制 8 个字典类型 + 54 条字典项到 `edu_dict_type` / `edu_dict_data`。

挂载方式（已定 A）：

- A（已定）：显式接口 `POST /edu/tenant/init`（`API-123`，平台超管 `edu:config:update`）+ `eduTenantInitRepairJob` 每日 03:30 补偿缺失项；
- B（不选）：system 模块发 `TenantCreatedEvent`，edu 侧 `@EventListener` 接收 —— 要改禁改区。

验收：`POST /admin-api/edu/tenant/init` 重复执行 3 次，角色数、配置数、字典数不翻倍；新租户管理员登录后 `/edu` 菜单可见。详见 `design/07-tenant-provisioning.md`。

### 4.14 D-14 · 导入方式（已定 A）

> **结论**：选了 A（同步导入，单次 ≤ 5000 行，逐行校验，全量通过才入库），不选 B（异步任务 + 轮询进度）。理由：5000 行在实测预算内（见 `08-nfr-verification.md` S3 同类批量接口 P95 ≤ 1500ms），异步要引入任务表、进度接口与失败重试三套东西；实测超 60s 再改异步（RISK-04）。

同步导入，单次上限 5000 行，逐行校验，返回「成功 N / 失败 M + 行号原因」；全量通过才入库（部分成功需显式开关 `import.partial=true`）。若实测 > 60s 再改异步（遗留观察项）。

### 4.15 D-15 · 退费审批（已定 A，配置驱动）

| 方案 | 做法 | 取舍 |
|---|---|---|
| A（已定） | 不审批（`refund.need-approve=false`），`edu:refund:create` 即可执行 | 流程短；风控靠权限与操作日志 |
| B | 走 yudao BPM | 有留痕；但 BPM 模块未启用，启用成本高且引入未验证依赖 |

**结论：选 A，不选 B。** 理由：Jonny 要求「做成配置项，不写死」——默认不审批保证小机构能一天跑完退费；需要审批的机构把开关打开，状态机自动走 `0 待确认 → 1 已退款`，无需改代码。

落地：配置键 `refund.need-approve`（默认 `false`），必须在【教育设置 → 退费】组暴露；开启后退费单 `status=0 待确认`，需 `edu:refund:confirm` 权限点（PERM 表中「退费确认」）二次确认才写负流水。

### 4.16 D-16 · 课时过期策略（已定 A）

> **结论**：选了 A（定时任务把过期课时写成 `type=6` 负流水并落库），不选 B（查询时按 `valid_to` 实时计算剩余）。理由：对账需要期初/期末快照，实时计算无法解释「上月剩余为什么变了」；落库后账户 `remaining` 与流水恒等。

定时任务 `eduLessonExpireJob`（每日 02:00）把 `valid_to < today AND remaining > 0` 的账户写 `type=6` 负流水并置 `status=3 已过期`。**落库，不靠查询计算**（对账需要期初/期末快照）。过期前 7 天站内提醒为 P1。

### 4.17 D-17 · 详情页形态（已定 B）

> **结论**：选了 B（独立路由页 `edu/student/detail/:id`，隐藏菜单 30290），不选 A（列表内抽屉）。理由：学员详情承载 8 个 Tab（基本信息/监护人/课时账户/订单/上课记录/跟进/试听/操作日志），抽屉宽度放不下；独立页可分享链接、可开多标签对照。

独立路由页 `edu/student/detail/:id`（隐藏菜单 30290），可分享、可多标签。

### 4.18 D-18 · 套餐到期/欠费拦截（已定 A + 宽限 7 天）

| 方案 | 做法 | 取舍 |
|---|---|---|
| A（已定） | 到期后 7 天内正常使用，第 8 天起只读：写接口 403，读接口与导出可用 | 友好；需维护一份「写接口白名单」判定（按 HTTP 方法 + 路径前缀 `create/update/delete/import/...`） |
| B | 完全禁止登录 | 简单；客户无法导出数据，续费谈判直接恶化 |

**结论：选 A，不选 B。** 理由：交付物对客户可见，到期就锁死会引发数据所有权争议；宽限期让续费有缓冲，同时用只读施压。

落地：平台级配置 `yudao.edu.tenant-expire-grace-days`（默认 `7`）；第 8 天起 `TenantExpireFilter` 对 `POST/PUT/DELETE` 返回 `1_003_000_005 TENANT_EXPIRED_READONLY`（错误码清单已登记）；导出接口（`GET`）不受限。

## 5. 与既有系统的冲突点（需评审确认）

| # | 冲突 | 影响 | 建议 |
|---|---|---|---|
| 1 | `system_menu` 是全局表，教育菜单一旦插入，所有租户共享定义 | 若某租户不需要某子菜单，只能靠套餐裁剪 | 菜单粒度按模块划分，套餐按机构类型勾选 |
| 2 | 菜单种子 311 个死链（上游遗留） | 超管登录白屏，可能掩盖 edu 菜单 | 本设计不解决，但 edu 菜单插入前应先清理或至少验证 edu 路由可跳转 |
| 3 | 全局字典无法按租户隔离 | 见 D-12 | 若选 B 需新增表 |
| 4 | `TenantServiceImpl` 建租户无业务初始化 | 新租户开通后 edu 模块无默认配置、无角色 | 开通后由管理端调用 `API-123 POST /edu/tenant/init`（幂等，返回六个计数）；漏调由 `eduTenantInitRepairJob` 每日 03:30 补偿。**不做**懒加载默认值兜底、**不手工建角色**，见 D-13 与 `design/07-tenant-provisioning.md` §2.1 |
| 5 | 后端 CI 跳过测试（`maven.yml:40`） | 实现阶段的单测不会在 CI 跑 | 子票验收必须本地跑测试并贴输出 |

## 6. 交付边界小结

- 本轮**没有**任何可运行代码，评审时不要期待「跑起来看效果」。
- SQL 脚本是**待评审产物**，未在任何库执行；执行需要单独确认。
- 前端页面、菜单数据插入、角色创建都属于后续子票。
- 设计层面已知的 12 条风险（含私有 BOM、菜单死链、CI 跳过测试、重复扣课、租户越权）登记在 `design/11-risks.md`，实现票开工前先读。
