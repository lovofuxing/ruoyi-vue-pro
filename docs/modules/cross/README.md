# cross · 跨模块总表

本目录存放无法归属单一模块的横向产物。每个编号只在本目录定义一次，模块文档只引用不复制：`API-` 与 `TBL-` 在模块 `design.md` 定义，其余总表在此。

| 文件 | 内容 | 规模 |
|---|---|---|
| 01-glossary.md | 术语表 | 16 条业务术语 |
| 02-permissions.md | 权限点总表 | 81 个（菜单 23 + 按钮 58） |
| 03-menu.md | 菜单树与种子 | 92 行菜单 |
| 04-errors.md | 错误码总表 | 73 条（含 `CLASS_COURSE_NOT_ENROLLED`、`HOMEWORK_*`） |
| 05-nfr.md | 非功能指标 | 响应时间 / 数据量 / 并发 / 可用性 |
| 06-acceptance.md | 验收矩阵总表 | 各模块 AC 汇总 + 非功能验收 |
| 07-decisions.md | 设计决策 | 52 条（D-01–D-52） |
| 08-risks.md | 风险登记 | 21 条（RISK-01–RISK-21） |
| 09-open-questions.md | 待决项 | 14 条（OP-01–OP-14） |
| 10-tenant-and-campus.md | 多租户与校区口径 | 一校区=一租户、落库、过滤、缓存、开通 |
| 11-boundaries.md | 禁止改动区 | 框架层 / 公共组件 / 既有接口 / 允许新增的三处接线 |
| 12-ui-style.md | 前端风格与布局基准 | 22 模块全量扫描 + 8 条硬约定 + 新模块照抄 6 步 |
| sql/V1__edu_menu_seed.sql | 菜单种子 | 92 行，写入全局 `system_menu` |
| sql/V2__edu_dict_seed.sql | 字典种子 | 8 类型 54 项，写入全局 `system_dict_type/_data` |
| sql/V3__edu_config_seed.sql | 租户配置种子 | 28 项，写入 `edu_tenant_config` |

## 编号总览

| 前缀 | 含义 | 编号范围 | 唯一定义处 |
|---|---|---|---|
| `API-` | 接口 | API-001 – API-154 | 各模块 `design.md` 第 2 节 |
| `TBL-` | 数据表 | TBL-01 – TBL-32 | 各模块 `design.md` 第 1 节 |
| `PERM-` | 权限点 | PERM-001 – PERM-081 | `02-permissions.md` |
| `D-` | 设计决策 | D-01 – D-52 | `07-decisions.md` |
| `RISK-` | 风险 | RISK-01 – RISK-21 | `08-risks.md` |
| `OP-` | 待决项 | OP-01 – OP-14 | `09-open-questions.md` |
| `FR-` | 功能点 | FR-<模块>-01 起 | 各模块 `prd.md` 第 3 节 |
| `AC-` | 验收标准 | AC-<模块>-01 起 | 各模块 `prd.md` 第 6 节 |
| `NFR-` | 非功能指标 | NFR-01 – NFR-10 | `05-nfr.md` |
