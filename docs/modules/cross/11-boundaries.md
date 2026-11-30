# 禁止改动区（框架层 / 公共组件 / 既有接口）

实现阶段只允许新增 `yudao-module-edu` 与三处接线，下列内容**一行都不许改**；确需改动须单独开票并写 ADR。

## 1. 框架层

| 路径 | 原因 |
|---|---|
| `yudao-framework/**` | 16 个 starter 是全产品共用底座，改一处影响所有模块与后续升级 |
| `yudao-dependencies/pom.xml` | 统一依赖版本；改动会波及全部模块构建 |
| 根 `pom.xml` 的 `<dependencyManagement>` | 同上；只允许在 `<modules>` 增加 `yudao-module-edu` 一行 |

## 2. 公共组件与既有模块

| 路径 | 原因 |
|---|---|
| `yudao-module-system/**` | 用户、角色、菜单、租户、字典属平台能力；教育模块只读不改 |
| `yudao-module-infra/**` | 文件、配置、日志、定时任务属平台能力；教育模块只读不改 |
| `TenantServiceImpl` | 租户开通主流程；本设计用 `API-124` 显式初始化 + 补偿任务，不改它 |
| `TenantPackageServiceImpl` | 改套餐会重写该套餐下全部租户的 `TENANT_ADMIN` 菜单（RISK-12） |
| `sql/mysql/ruoyi-vue-pro.sql`、`sql/mysql/quartz.sql` | 上游种子与结构快照；教育菜单与字典走独立种子脚本 |

## 3. 既有接口契约

| 接口 | 约束 |
|---|---|
| `/admin-api/system/**` | 出入参、错误码、权限码不变；教育模块不新增 system 接口 |
| `/admin-api/infra/**` | 同上；导入文件复用 `infra_file`，不新增字段 |
| 登录与权限信息接口 | `/system/auth/get-permission-info` 返回结构不变，教育菜单靠 `system_menu` 新增行接入 |

## 4. 允许新增的三处接线

1. 根 `pom.xml` `<modules>` 增加 `<module>yudao-module-edu</module>`。
2. `yudao-server/pom.xml` 增加 `yudao-module-edu` 依赖。
3. `yudao-server/src/main/resources/application.yaml` 增加 `yudao.edu.*` 配置段（11 项）。

除此之外，实现阶段的新增文件全部落在 `yudao-module-edu/**` 内。
