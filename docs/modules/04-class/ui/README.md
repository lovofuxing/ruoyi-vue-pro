# 04 班级与分班 · 页面设计（ui）

本目录与 [`../flows/`](../flows/README.md) 分工固定：**流程图管「点了发生什么」**（接口、错误码、数据变化、验收点），**草图管「按钮摆在哪」**（区域编号、排列顺序、形态、可见与禁用条件）。两层互相链接，不互相复制。本目录只写文档，不改 `src/`、不建表、不执行 SQL。

所有草图以现有前端框架为基准（`yudao-ui-admin-vben`，路由与组件均来自 `apps/web-antd`），不自造设计系统；对照关系见 [§5 与现有前端框架的对应关系](#5-与现有前端框架的对应关系)。

```text
教务中心 /academic
  └ 班级管理 /academic/class（菜单 30113，edu:class:query）
        ├ 列表（默认视图）                    → 班级管理-列表.md ①-⑤
        ├ 详情弹窗（VbenModal，900px）        → 班级管理-列表.md ⑥（基本信息 + 课程明细 + 学员页签）
        └ 新增 / 编辑弹窗（VbenModal，900px）  → 班级管理-新增与编辑弹窗.md（基本信息 / 课程明细 / 教学参数）
```

## 1. 页面清单

- [班级管理 · 列表](班级管理-列表.md)：路由 `/academic/class`（菜单 30113）｜权限点 `edu:class:query`（PERM-007）｜需要草图：是｜覆盖筛选、列表、详情弹窗（基本信息 + 课程明细只读子表 + 学员页签）。
- [班级管理 · 新增与编辑弹窗](班级管理-新增与编辑弹窗.md)：路由 `/academic/class`（弹窗态，无独立路由）｜权限点 `edu:class:create`（PERM-042）、`edu:class:update`（PERM-044）｜需要草图：是｜覆盖基本信息（含课程多选）、课程明细子表、教学参数 8 项。
- [班级管理 · 详情页](班级管理-详情页.md)：路由 `/edu/class/detail/:id`（复用隐藏菜单 `30191`，`visible=0`，不新增 `system_menu` 行）｜权限点 `edu:class:query`（PERM-007），各页签另有 `edu:schedule:query` / `edu:lesson:query` / `edu:attendance:query` / `edu:homework:query`｜需要草图：是｜覆盖 6 个页签：基本信息、学员、排课信息、班级课表、上课记录、课后作业（`D-39`）。
- 班级详情弹窗形态已废止（`D-39`）：列表页 ⑥ 层不再挂详情弹窗，「详情」改为路由跳转独立页；`D-11` 抽屉口径对本页不再适用，对其余模块继续有效。
- 班级学员独立页：不单独出页，学员主数据归 `02-student`，本目录只画班级内的学员页签。
- 页面与菜单的唯一对应：只有「班级管理 · 列表」是菜单页（30113、`/academic/class`、`edu:class:query`）；另外两份文件是同一菜单页内的弹窗，不新增路由、不新增 `system_menu` 行。`../README.md` §2 的菜单表只登记菜单页，与本清单不冲突。

## 2. 画布与区域规范

- 画布 1440px：侧边栏 224px（`packages/@core/preferences/src/config.ts:101` 默认值）+ 内容区 1216px，只用等宽字符，不用图片。
- 六个固定区域（**仅文档阅读用**，不对应任何组件属性）：① 面包屑与页面标题 / ② 筛选与搜索 / ③ 主操作 / ④ 列表或表单主体 / ⑤ 分页与统计 / ⑥ 弹窗层（单独画在正文下方）。
- 行内按钮顺序固定「查看 → 修改 → 业务动作（分班、转班、退班、结课、开放约课等） → 删除」，删除在最右且为危险色文字链接。
- 主按钮一律在 ③ 最右；只有一个主操作时不设 ③，直接放在 ① 右侧。
- 二次确认与批量操作入口必须标出触发条件。

## 3. 按钮分布表覆盖核对

本表一行对应一个权限点，行数 = 本模块权限点数 = 4（分母来自 `../../cross/02-permissions.md`：PERM-007 菜单 + PERM-042 / PERM-043 / PERM-044 按钮）。表头不写前导竖线，使 `grep -c '^| '` 只统计数据行。

序号 | 按钮文案 | 所在区域 | 所在页面 | 权限点 | 点击后 → FR 流程图 | 涉及接口
--- | --- | --- | --- | --- | --- | ---
| 1 | 进入页面、筛选、查看详情、导出 | ①②④⑥ | 班级管理-列表 | `edu:class:query`（PERM-007） | [FR-04-00](../flows/FR-04-00-班级列表与详情查询.md) | API-051、API-052、API-053、API-054、API-058 |
| 2 | 新增班级、保存（新增态） | ①⑥ | 班级管理-列表、班级管理-新增与编辑弹窗 | `edu:class:create`（PERM-042） | [FR-04-01a](../flows/FR-04-01a-新增班级.md) | API-048 |
| 3 | 修改、开班、结课、取消班级、分班、转班、退班、移出、教学参数、课程多选、保存（编辑态） | ④⑥ | 班级管理-列表、班级管理-新增与编辑弹窗 | `edu:class:update`（PERM-044） | [FR-04-01b](../flows/FR-04-01b-编辑班级.md)、[FR-04-02](../flows/FR-04-02-分班与转退班.md)、[FR-04-05](../flows/FR-04-05-结课与取消.md)、[FR-04-09](../flows/FR-04-09-班级教学参数.md) | API-049、API-055、API-056、API-057、API-079 |
| 4 | 删除 | ④ 行内 | 班级管理-列表 | `edu:class:delete`（PERM-043） | [FR-04-11](../flows/FR-04-11-删除班级.md) | API-050 |

`API-059` `/admin-api/edu/class/update-courses` 已作废（D-37）：班级课程随 `API-048` / `API-049` 同事务提交，`FR-04-10-班级关联课程` 流程图与「关联课程」页签一并删除；转班改由 `API-079` 承接（D-38）。

## 4. 契约缺口（RISK）

模块目录的局部风险按 `RISK-<模块号>-<序号>` 编号（全局号 `RISK-01–RISK-15` 已在 `../../cross/08-risks.md` 占用）；本目录只有 04 这一条，写作 `RISK-04-01`；05-schedule 里同源的导出缺口写作 `RISK-05-01`，两处指向同一事实。

- **RISK-04-01 导出没有独立接口登记**：`../flows/README.md` 把班级 / 学员列表导出登记为「次要按钮并入 FR-04-00 主图」，配置项 `yudao.edu.export-max-rows` = 2000；但 `../flows/FR-04-00-班级列表与详情查询.md` 的接口表只有 API-051 / 052 / 053 / 054 / 058，没有导出接口与错误码。本目录按 flows 索引登记导出归属，不自行发明接口；实现票开跑前需 flows 维护人补一行导出接口（建议复用列表查询参数 + `export-max-rows` 上限），或改由实现票携带该契约。

## 5. 与现有前端框架的对应关系

本节是 04 与 05 两个模块（以及后续 12 个模块）草图的统一实现基准，8 条均为可核对约定，逐条对应 `yudao-ui-admin-vben`（`apps/web-antd`）的现有代码。**本节的注册处是 [cross/12-ui-style.md](../../cross/12-ui-style.md)：全量扫描数据、8 条约定的唯一版本、新模块照抄 6 步都在那里，本节只保留与页面直接相关的表述，两者冲突以 12-ui-style 为准。**

1. 页面骨架统一 `Page`（`@vben/common-ui`）+ `Card` + 内容组件；不自造布局容器（核对依据：`src/views/system/user/index.vue`）
2. 列表一律 `useVbenVxeGrid`（`#/adapter/vxe-table`），是 vxe-table 而非 ant-design-vue `Table`（核对依据：同上）
3. 搜索区由 `useGridFormSchema()` 生成，默认可展开/收起，不自绘筛选条（核对依据：同上）
4. 新增/编辑用 `useVbenModal`（居中弹窗）+ `destroyOnClose: true`，不用右侧抽屉；抽屉只用于详情与工作台（核对依据：`src/views/system/user/modules/form.vue`）
5. 表单用 `useVbenForm`：`labelWidth: 100`、`layout: 'horizontal'`、字段容器 `wrapperClass: 'grid-cols-2'\`（≤12 项表单 2 列，>12 项 3 列；实测 labelWidth 分布 80/120/110/100，本项目固定 100）（核对依据：`src/views/system/user/modules/form.vue`）
6. 行操作用 `TableAction` + `ACTION_ICON`：`actions` 放 1–3 个高频动作，其余进 `drop-down-actions`「更多」；操作列 `fixed: 'right'`、宽度 130–240px（本项目 04 列表 220px、05 计划 240px）；删除用 `danger` 并走 `confirm()`（核对依据：`src/views/system/user/index.vue`）
7. 分页用 `VxeGrid` 内建底右分页器；空态、加载态、无权限态由框架给出，不自绘（核对依据：同上）
8. 侧边栏宽度取框架默认 224px（`packages/@core/preferences/src/config.ts:101`）；内容区宽度 = 1440 − 224（核对依据：同上）

草图里出现的 ①–⑥ 区域编号与等宽字符画布**只用于文档阅读**，不对应任何组件属性；实现时以本节 8 条为准。
