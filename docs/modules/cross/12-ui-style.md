# 前端风格与布局基准（12 · UI Style）

本文件是全部模块 UI 草图的**唯一风格注册处**：扫描数据、8 条硬约定、基准页面映射、新模块照抄步骤都在这里定义一次，模块 `ui/README.md` 只引用不复制。

- 扫描对象：`lovofuxing/yudao-ui-admin-vben`，分支 `master`，HEAD `9080277a4`（`chore(other): 加 PR 模板（票号锚点+六节正文）ALTA-14 (#2)`）。
- 扫描范围：`apps/web-antd/src`（业务页面与适配层），只计 `.vue` 文件；`packages/*` 是框架层，不作为页面风格样本。
- 目标：所有模块草图必须能对到真实页面，**不许凭空设计**。

## 1. 全量扫描结果

复跑命令（在 `yudao-ui-admin-vben` 根执行，逐条可核对）：

```bash
git log --oneline -1
find apps/web-antd/src/views -name '*.vue' | wc -l                      # 1,927
for k in useVbenVxeGrid TableAction useVbenModal useVbenDrawer Descriptions Tabs; do
  printf '%s %s\n' "$k" "$(grep -rl "$k" apps/web-antd/src --include='*.vue' | wc -l)"
done
grep -rl 'a-table' apps/web-antd/src --include='*.vue' | wc -l           # 0
grep -rho 'labelWidth: *[0-9]*' apps/web-antd/src --include='*.vue' | sort | uniq -c | sort -rn
grep -rho 'grid-cols-[0-9]' apps/web-antd/src --include='*.vue' | sort | uniq -c | sort -rn
```

逐模块统计（列含义：页面 = `.vue` 文件数；grid = 用 `useVbenVxeGrid` 的文件；操作列 = 用 `TableAction` 的文件；Modal = 用 `useVbenModal`；Drawer = 用 `useVbenDrawer`；Tabs = 用 Tabs）：

| 模块 | 页面 | grid | 操作列 | Modal | Drawer | Tabs |
|---|---|---|---|---|---|---|
| `_core` | 22 | 1 | 0 | 0 | 0 | 1 |
| ai | 147 | 24 | 24 | 57 | 17 | 11 |
| bpm | 110 | 25 | 16 | 48 | 10 | 7 |
| crm | 76 | 40 | 36 | 48 | 0 | 22 |
| dashboard | 7 | 0 | 0 | 0 | 0 | 0 |
| erp | 63 | 41 | 33 | 38 | 0 | 0 |
| fms | 80 | 22 | 10 | 42 | 0 | 1 |
| hrm | 203 | 76 | 53 | 105 | 8 | 20 |
| im | 98 | 15 | 12 | 14 | 0 | 1 |
| infra | 74 | 22 | 18 | 49 | 0 | 9 |
| iot | 98 | 20 | 15 | 32 | 2 | 6 |
| mall | 188 | 49 | 35 | 72 | 0 | 5 |
| member | 29 | 17 | 8 | 14 | 0 | 3 |
| mes | 317 | 154 | 119 | 203 | 0 | 21 |
| mp | 42 | 10 | 9 | 12 | 0 | 3 |
| oa | 161 | 54 | 40 | 111 | 0 | 4 |
| pay | 20 | 11 | 9 | 20 | 0 | 0 |
| pms | 79 | 32 | 24 | 46 | 8 | 13 |
| report | 5 | 1 | 1 | 2 | 0 | 0 |
| system | 68 | 27 | 26 | 60 | 0 | 0 |
| wms | 40 | 14 | 14 | 22 | 0 | 0 |

全局用量：`useVbenVxeGrid` 655 文件、`TableAction` 503、`useVbenModal` 999、`useVbenDrawer` 45、`Descriptions` 126、`Tabs` 152、ant-design-vue `Table` / `a-table` **0**。

实测尺寸分布：

| 项 | 实测分布（文件数） | 本项目取值 |
|---|---|---|
| `labelWidth` | 80（76）、120（65）、110（47）、100（47）、90（16） | **100** |
| 字段栅格 `wrapperClass` | `grid-cols-2`（128）、`grid-cols-3`（110）、`grid-cols-1`（73） | ≤12 项 → `grid-cols-2`；>12 项 → `grid-cols-3` |
| Modal 宽度 | `w-[560px]`（22）、`w-[520px]`（21）、`w-[900px]`（18）、`w-[760px]`（17）、`w-[680px]`（17）、`w-[600px]`（16） | 班级 900、课次/计划 720、确认类 480 |
| 侧边栏宽度 | `packages/@core/preferences/src/config.ts:101` `width: 224` | 224（画布 1440，内容区 1216） |

口径差异说明：ALTA-20 的票面评论另给过一组数（2,027 个 `.vue` / 537 个列表页 / `Descriptions` 221）。本节数字为同一 HEAD 上按上述命令复跑结果，扫描范围收在 `apps/web-antd/src` 且只计 `.vue`；两组的逐模块 grid / 操作列 / Modal / Drawer 四列数值完全一致，结论与 8 条约定不随口径变化。引用规模数字时以本节为准。

## 2. 八条硬约定

1. **列表页 = `Page` + `Card` + `Card content` 内 `useVbenVxeGrid`**。禁止用 ant-design-vue `Table` / `a-table`（全仓 0 处）。
2. **新增 / 编辑一律 `useVbenModal`**（居中弹窗，`destroyOnClose: true`）。`useVbenDrawer` 只用于详情、工作台类场景（全仓 45 处，集中在 ai / pms / infra 等）；列表页的增改不用抽屉。
3. **行内操作 = `TableAction`**：`actions` 放 1–3 个高频动作（`ACTION_ICON` 图标 + 文案 + `auth` 权限码），其余进 `drop-down-actions`「更多」；操作列 `fixed: 'right'`，宽度 130–240px（本项目 04 班级列表 220px、05 排课计划 240px）。
4. **表单 = `useVbenForm`**：`layout: 'horizontal'`、`labelWidth: 100`、字段容器 `wrapperClass: 'grid-cols-2'`（>12 项改 `grid-cols-3`）；搜索区用 `useGridFormSchema()` 生成，不自绘筛选条。
5. **Modal 宽度按内容选档**：班级新增/编辑 `w-[900px]`、课次与排课计划 `w-[720px]`、确认类（删除 / 冲突确认）`w-[480px]`；不出现抽屉形式的新增/编辑。
6. **详情 = `Descriptions`**（全仓 126 文件）+ `Tabs` 组织多页签，不自造「详情抽屉」；只读表单也用 `Descriptions` 渲染，不复用可编辑 `VbenForm`。
7. **侧边栏 224px**（`packages/@core/preferences/src/config.ts:101`），画布按 1440，内容区 = 1440 − 224 = 1216px。
8. **空态 / 加载 / 无权限 / 分页全部用框架自带**（vxe-grid 的 `emptyText`、`loading`、`pagerConfig`），草图中只标注「框架自带」，不自造组件。

## 3. 基准页面映射

草图开头一律写明用哪个真实页面做基准，按下表选（路径前缀 `apps/web-antd/src/views/`）：

| 页面类型 | 基准文件 | 照抄的部分 |
|---|---|---|
| 列表页（分页 + 搜索 + 行操作） | `system/user/index.vue` | `Page`/`Card`/`useVbenVxeGrid` 列定义、`TableAction` 操作列、`useGridFormSchema` 搜索区 |
| 表单弹窗（新增 / 编辑） | `system/user/modules/form.vue` | `useVbenModal` + `useVbenForm` 结构、`destroyOnClose`、提交后 `gridApi.query()` |
| 树表（部门 / 分类层级） | `system/dept/index.vue` | 树形 `treeConfig` 与展开控制；只在页面本身是树结构时使用 |
| 详情（只读多字段） | `system/user/index.vue` 的详情弹窗 | `useVbenModal` + `Descriptions` |
| 自绘时间轴（课表周 / 月视图） | 无对应上游页面 | 框架无现成组件，按 `05-schedule/ui/排课管理-课表.md` 的例外说明实现 |

## 4. 新模块照抄 6 步

1. **抄列表页骨架**：复制 `system/user/index.vue` 的 `Page` + `Card` + `useVbenVxeGrid` 结构，改 `gridOptions.columns` 与 `proxyConfig.ajax.query` 指向本模块 `page` 接口。
2. **定列宽与操作列**：列宽按内容给值，操作列固定 `fixed: 'right'`、宽 220–240px；`actions` 只留 1–3 个高频动作，其余进 `drop-down-actions`。
3. **抄表单弹窗**：新建 `modules/form.vue`，`useVbenModal({ destroyOnClose: true })` + `useVbenForm({ layout: 'horizontal', commonConfig: { labelWidth: 100 }, wrapperClass: 'grid-cols-2' })`，弹窗宽度按第 2 节约定 5 选档。
4. **写 schema 而非手写模板**：表单项用 `formApi.updateSchema()` / schema 数组声明，校验规则写在 schema 里，不在模板里手写 `a-form-item`。
5. **接权限**：每个 `TableAction` 项写 `auth: '模块:资源:动作'`，与后端 `@PreAuthorize("@ss.hasPermission('...')")` 一一对应；菜单级权限由后端 `system_menu.permission` 驱动。
6. **自查三条命令**：`grep -rn "a-table" docs/modules/<模块>/ui`（应为空）、`grep -rn "新增与编辑抽屉" docs/modules/<模块>/ui`（应为空）、`grep -c "VxeGrid\|VbenModal\|TableAction\|VbenForm" docs/modules/<模块>/ui/*.md`（每个草图文件都必须 ≥1）。

## 5. 已按本节改造的页面

- `04-class/ui/班级管理-列表.md`、`04-class/ui/班级管理-新增与编辑弹窗.md`
- `05-schedule/ui/排课管理-课表.md`、`05-schedule/ui/排课计划-列表与生成课次.md`
- 两份 `ui/README.md` 的第 5 节（「与现有前端框架的对应关系」）引用本节，冲突以本节为准。

## 6. 例外与风险

- 课表周 / 月视图是自绘时间轴网格（上游无同类页面），只有列表视图走 `useVbenVxeGrid`；已在 `05-schedule/ui/README.md` 第 5 节末尾登记为两处例外之一。
- 课次卡片上的行内动作与 `TableAction` 同序（查看 → 修改 → 业务动作 → 删除），但渲染载体是卡片不是表格行，属第二处例外。
