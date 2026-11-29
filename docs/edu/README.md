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
| 9 | [design/03-api-contract.md](design/03-api-contract.md) | 接口路径、入参、出参、错误码 |
| 10 | [design/04-permissions-and-menu.md](design/04-permissions-and-menu.md) | 权限点、角色矩阵、菜单种子 |
| 11 | [design/05-config-and-nfr.md](design/05-config-and-nfr.md) | 配置项默认值、非功能数字 |
| 12 | [design/06-boundaries-and-decisions.md](design/06-boundaries-and-decisions.md) | 禁止改动区、待决策选型（两方案） |

设计稿 SQL（`design/sql/`，均未在任何数据库执行）：

| 脚本 | 内容 | 幂等方式 |
|---|---|---|
| [V1__edu_schema.sql](design/sql/V1__edu_schema.sql) | 20 张业务表 | `CREATE TABLE IF NOT EXISTS` + 索引内联 |
| [V2__edu_menu_seed.sql](design/sql/V2__edu_menu_seed.sql) | 1 目录 + 20 菜单 + 50 按钮权限 | `ON DUPLICATE KEY UPDATE`（主键 id） |
| [V3__edu_dict_seed.sql](design/sql/V3__edu_dict_seed.sql) | 8 个字典类型 + 54 条字典项 | 同上 |
| [V4__edu_config_seed.sql](design/sql/V4__edu_config_seed.sql) | 17 项租户默认配置（模板） | `(tenant_id, config_key)` 唯一键 |

## 3. 一页纸结论

- **首发主链路**：招生线索 → 报名收费 → 排课点名 → 课消对账，退费在首发内。
- **首发不做**：家长端、微官网、营销活动、工资、跨校转课、在线商城、支付通道直连、储值卡、人脸考勤。
- **租户**：一个校区 = 一个租户；平台运营方管开通、套餐、到期与功能开关；租户内不做校区维度。
- **技术落点**：新增独立模块 `yudao-module-edu`（单模块扁平结构），全部业务表继承 `TenantBaseDO`，接口统一 `/admin-api/edu/**` + `@PreAuthorize`。
- **本期产出**：20 张表、114 个接口、65 个权限点（71 条菜单行）、6 个状态机、26 项配置（9 平台级 + 17 租户级）、13 组待决策选型（D1-D13）。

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
| v0.1 | 2026-11-29 | 首版设计稿：范围、模块、功能、字段、流程、数据模型、接口、权限、配置、NFR、禁改区、待决策 |
