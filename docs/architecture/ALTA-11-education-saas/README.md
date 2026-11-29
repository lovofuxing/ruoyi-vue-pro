# 教育 SaaS 需求与设计文档集

> 状态：**设计稿（未开发）**。本目录只承载「需求 + 设计」两个阶段的产物，不含业务代码、不含可执行迁移。
> 关联票：ALTA-11「参考系统全量业务分析」→ design 阶段；立项卡 v2（2026-11-29 定稿）。
> 事实来源：参考系统 `xue.yunvip123.com` 的只读采集（Stage 1 模块地图、Stage 2 销售中心试点，证据在各子票），以及本仓库 `master-jdk25` 的框架现状。参考系统只提供「需求长什么样」，不决定「我们怎么做」。

## 1. 本阶段边界

Jonny 于 2026-11-29 裁定：

1. **只做需求与设计两个阶段，不进入开发**，不写业务代码。
2. 交付物是**全套需求文档 + 设计方案**：流程图、模块业务、功能清单、字段清单等。
3. 文档**放进项目仓库留存**，不是只发在票里。
4. 一个校区 = 一个租户；跨校区按跨租户处理，不建租户内校区维度。

因此本目录中的 SQL、Java 包结构、接口路径都是**设计产物**：用于评审与后续拆票，本轮不执行、不编译、不合并。

## 2. 阅读顺序

| # | 文档 | 回答什么问题 |
|---|---|---|
| 1 | [requirements/01-scope-and-roles.md](requirements/01-scope-and-roles.md) | 产品是什么、卖给谁、租户怎么划、谁在用 |
| 2 | [requirements/02-module-map.md](requirements/02-module-map.md) | 九个业务模块各做什么、首发做哪些 |
| 3 | [requirements/03-functional-spec.md](requirements/03-functional-spec.md) | 首发每个页面/功能点的入口、操作、结果 |
| 4 | [requirements/04-field-spec.md](requirements/04-field-spec.md) | 每个实体的字段、类型、必填、来源、列表/表单/详情可见性 |
| 5 | [requirements/05-flows-and-states.md](requirements/05-flows-and-states.md) | 主链路流程图与各实体状态机 |
| 6 | [requirements/06-acceptance-matrix.md](requirements/06-acceptance-matrix.md) | 立项卡成功指标如何被验证 |
| 7 | [design/01-architecture.md](design/01-architecture.md) | 新模块怎么落进 yudao、分层与依赖 |
| 8 | [design/02-data-model.md](design/02-data-model.md) | 表、关系、索引、多租户判定、迁移策略 |
| 9 | [design/03-api-contract.md](design/03-api-contract.md) | 接口 `API-001` – `API-127`：路径、方法、入参、出参、错误码、权限点 |
| 10 | [design/04-permissions-and-menu.md](design/04-permissions-and-menu.md) | 权限点、角色矩阵、菜单种子 |
| 11 | [design/05-config-and-nfr.md](design/05-config-and-nfr.md) | 配置项默认值、非功能数字 |
| 12 | [design/06-boundaries-and-decisions.md](design/06-boundaries-and-decisions.md) | 禁止改动区、决策登记表（`D-01` – `D-18`，每条写明选了哪个、不选哪个、理由） |
| 13 | [design/07-tenant-provisioning.md](design/07-tenant-provisioning.md) | 新租户开通时角色/授权/配置/字典怎么自动就位（D-13 落地） |
| 14 | [design/08-nfr-verification.md](design/08-nfr-verification.md) | 非功能指标怎么测：压测环境、数据构造、命令、可用性与备份演练 |
| 15 | [design/10-table-spec.md](design/10-table-spec.md) | 22 张表逐字段规格（`TBL-01` – `TBL-22`）：字段名/类型/可空/默认值/索引 |
| 16 | [design/11-risks.md](design/11-risks.md) | 12 条风险（`RISK-01` – `RISK-12`）：触发条件、影响、缓解动作、验证方式 |

设计稿 SQL（`design/sql/`，均未在任何数据库执行）：

| 脚本 | 内容 | 幂等方式 |
|---|---|---|
| [V1__edu_schema.sql](design/sql/V1__edu_schema.sql) | 22 张业务表（含租户级字典 2 张） | `CREATE TABLE IF NOT EXISTS` + 索引内联 |
| [V2__edu_menu_seed.sql](design/sql/V2__edu_menu_seed.sql) | 1 目录 + 21 菜单（16 可见 + 5 隐藏）+ 51 按钮权限 = 73 行 | `ON DUPLICATE KEY UPDATE`（主键 id） |
| [V3__edu_dict_seed.sql](design/sql/V3__edu_dict_seed.sql) | 8 个字典类型 + 54 条字典项（**租户模板**，写 `edu_dict_*`） | `(tenant_id, type)` / `(tenant_id, dict_type, value)` 唯一键 |
| [V4__edu_config_seed.sql](design/sql/V4__edu_config_seed.sql) | 17 项租户默认配置（模板） | `(tenant_id, config_key)` 唯一键 |

## 2.1 机构（tenant）与校区（campus）口径

**一个校区 = 一个租户。系统里没有 `campus` 表，也没有 `campus_id` 字段。**

| 概念 | 落库 | 查询过滤 | 说明 |
|---|---|---|---|
| 机构/校区 | `system_tenant.id` | `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?` | 一套代码服务多个校区，数据物理同库、逻辑隔离 |
| 教育业务数据 | 22 张表均带 `tenant_id`，DO 继承 `TenantBaseDO` | 同上，**禁止手写 `tenant_id` 条件** | 定时任务/异步线程用 `TenantUtils.execute(tenantId, ...)` 传上下文 |
| 平台级数据 | `system_tenant` / `system_menu` / `system_tenant_package` | 不隔离 | 菜单全局共享，按套餐 `menu_ids` 裁剪 |
| 跨校区 | 跨租户 | 首发不做 | 学员转校、集团合并报表都属跨租户，需另立设计（见 D-02） |

推论：

- 「总部看多个校区」不是本产品的首发能力；连锁客户按「每家校区一个租户 + 各自登录」交付。
- 同一手机号在不同租户可以是不同学员，唯一索引因此一律是 `(tenant_id, 业务键)`。
- 缓存键必须带租户前缀 `edu:tenant:{tenantId}:`，否则 A 校数据会串到 B 校。

## 2.2 产物编号规范

| 前缀 | 含义 | 编号范围 | 唯一定义处 | 必写内容 |
|---|---|---|---|---|
| `API-` | 接口 | `API-001` – `API-127` | `design/03-api-contract.md` §2 | 路径 / 方法 / 入参 / 出参 / 错误码 / 权限点 |
| `TBL-` | 数据表 | `TBL-01` – `TBL-22` | `design/10-table-spec.md` | 字段名 / 类型 / 可空 / 默认值 / 索引 / 多租户与校区字段 |
| `PERM-` | 权限点 | `PERM-001` – `PERM-067` | `design/04-permissions-and-menu.md` §2.1 | 权限码 / 名称 / 类型 / 菜单 id |
| `D-` | 设计决策 | `D-01` – `D-18` | `design/06-boundaries-and-decisions.md` §4 | 选了哪个 / 不选哪个 / 理由 |
| `FR-` | 功能点（PRD 视图） | `FR-01` – `FR-03` | `requirements/02-module-map.md` §3、`03-functional-spec.md` §7.5 | 位置 / 判据 / 字段 / 可见角色 |
| `RISK-` | 风险 | `RISK-01` – `RISK-12` | `design/11-risks.md` | 触发条件 / 影响 / 缓解动作 / 验证方式 |

规则：编号连续、不跳号；新增或删除必须整段重排并在版本表留痕；子票、审查意见、验收报告引用这些产物时只写编号，不写标题。

## 3. 一页纸结论

- **首发主链路**：招生线索 → 报名收费 → 排课点名 → 课消对账，退费在首发内。
- **首发不做**：家长端、微官网、营销活动、工资、跨校转课、在线商城、支付通道直连、储值卡、人脸考勤。
- **租户**：一个校区 = 一个租户；平台运营方管开通、套餐、到期与功能开关；租户内不做校区维度。
- **技术落点**：新增独立模块 `yudao-module-edu`（单模块扁平结构），全部业务表继承 `TenantBaseDO`，接口统一 `/admin-api/edu/**` + `@PreAuthorize`。
- **本期产出**：22 张表（`TBL-01` – `TBL-22`）、127 个接口（`API-001` – `API-127`）、55 个错误码、67 个权限点（`PERM-001` – `PERM-067`，73 条菜单行）、6 个状态机、28 项配置（11 平台级含 3 个单号前缀 + 17 租户级）、18 条设计决策（`D-01` – `D-18`，全部已定）、12 条风险（`RISK-01` – `RISK-12`）。

## 4. 与参考系统的关系

| 参考系统模块 | 本产品处理 |
|---|---|
| 销售中心 | 首发核心，按主链路重做，不照抄字段 |
| 教务中心 | 首发核心（学员/课程/班级/课表/点名/课消），约课、会员卡、商城、人脸考勤后置 |
| 财务中心 | 首发只做订单、收款、退费、课消记录、对账；审批、储值、工资后置 |
| 数据中心 | 首发只做首页工作台与对账；经营报表后置 |
| 家校互动 / 营销中心 / 跨校管理 / 增值服务 | 首发不做，保留信息架构参考 |
| 机构设置 | 复用 system/infra（员工、角色、菜单、日志、文件），只补教育域配置 |

参考系统内部有同语义多份实现（成绩单 3 套、问卷 2 套、班级详情 2 套），本产品**一律只保留一套**，见 `requirements/02-module-map.md` §5。

## 5. 版本

| 版本 | 日期 | 变更 |
|---|---|---|
| v0.7 | 2026-11-29 | 方案审查第四轮 3 项整改：`06-boundaries-and-decisions.md` D-10 的 `refund.max-days` 默认值由「0（不限）」改为「90 天（0 = 不限）」，与 A1 裁决及各文档对齐；`06-acceptance-matrix.md` S1 交付物口径改「17 篇 Markdown（1 总览 + 6 PRD + 10 设计）」并给出可执行证据；S5 证据路径 `edu_schema.sql` → `V1__edu_schema.sql`，A3 建表命令同步改正；`design/06` §1 交付物计数写明口径 |
| v0.6 | 2026-11-29 | 方案审查第三轮 2 项整改：`03-api-contract.md` 编号规则上限改 `API-001`–`API-127`；`06-boundaries-and-decisions.md` §5 冲突点 4 与 `04-permissions-and-menu.md` 角色说明统一改「`API-123` 显式初始化 + 每日补偿」，删除「懒加载兜底 / 手工建角色」旧口径 |
| v0.1 | 2026-11-29 | 首版设计稿：范围、模块、功能、字段、流程、数据模型、接口、权限、配置、NFR、禁改区、待决策 |
| v0.5 | 2026-11-29 | 配置评审 A1–A6 与方案审查第二轮 7 项整改：`refund.max-days` 90、`trial.remind.hours` 24、`dashboard.show-finance` 改角色可见矩阵；扣课顺序写成三步判定链（`gift_first` 废弃）；新增「欠课时学员清单」`FR-01` 与「今日冲突课次」`FR-02`（`API-125`–`API-127`）；租户开通改为显式 `API-123` + 补偿任务，不发 `TenantCreatedEvent`；余额不足、对账失败、撤销/调整权限码纠正；验收矩阵补 J1–J3 |
| v0.4 | 2026-11-29 | 方案审查（审查乙）16 项一致性缺陷整改:接口表头/分隔行统一 8 列；错误码常量名与清单对齐（`CONFIG_KEY_NOT_EXISTS`、`DICT_TYPE_NOT_EXISTS`）；配置保存与余额不足错误码改正确业务域；菜单树与 `V2` 种子逐行对齐（16 可见 + 5 隐藏 + 51 按钮 = 73 行，含数据字典）；补「数据字典」功能点 §3.16；学员来源/意向/年级改租户字典；回收键、宽限键、脱敏键统一命名；`08` 构造量与 P95 阈值、RPO/RTO 对齐 `05` |
| v0.3 | 2026-11-29 | 按 Jonny 2026-11-29 验收裁决回填：`D-01` / `D-05` / `D-09` / `D-15` / `D-18` 由「待决策」改「已定」并写明裁决；`lesson.conflict.mode` 默认改 `all_warn`；退费审批改配置项驱动；套餐到期改「只读 + 宽限 7 天」；【教育设置】扩为 9 组 17 项全可配；新增租户开通初始化清单（只登记不实现）；全套产物按 `API-` / `TBL-` / `PERM-` / `D-` / `RISK-` 统一编号，新增 `10-table-spec.md`、`11-risks.md`；错误码 48→55，平台配置 9→11 |
| v0.2 | 2026-11-29 | 按设计评审 11 条意见整改：决策编号重排 D-01–D-18；学员状态与公有池口径统一；课消唯一索引改「有效行部分唯一」+ 生成列；试听过期改落库；补导入日志字段与租户级字典表（表数 20→22）；补 `force` 参数与试听转化/点名改状态/订单编辑完整契约；新增 `07-tenant-provisioning.md`、`08-nfr-verification.md`；补「机构与校区口径」专章 |
