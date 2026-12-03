# 权限点总表（PERM-001 – PERM-081）

规则：权限码格式 `edu:<资源>:<动作>`；权限点由菜单种子 `system_menu.permission` 唯一定义，接口上的 `@PreAuthorize("@ss.hasPermission('...')")` 必须与之一致。新增权限点须同时改本表、`03-menu.md` 与 `sql/V1__edu_menu_seed.sql`，三处不一致视为未定稿。

| 编号 | 权限码 | 名称 | 类型 | 所属菜单 id |
|---|---|---|---|---|
| `PERM-001` | `edu:student:pool:query` | 线索管理 | 菜单 | `30101` |
| `PERM-002` | `edu:follow-up:query` | 跟进管理 | 菜单 | `30102` |
| `PERM-003` | `edu:trial:query` | 试听记录 | 菜单 | `30103` |
| `PERM-004` | `edu:warning:query` | 预警提醒 | 菜单 | `30104` |
| `PERM-005` | `edu:student:query` | 学员管理 | 菜单 | `30111` |
| `PERM-006` | `edu:course:query` | 课程管理 | 菜单 | `30112` |
| `PERM-007` | `edu:class:query` | 班级管理 | 菜单 | `30113` |
| `PERM-008` | `edu:lesson:query` | 排课管理 | 菜单 | `30114` |
| `PERM-009` | `edu:attendance:query` | 点名考勤 | 菜单 | `30115` |
| `PERM-010` | `edu:teacher:query` | 老师管理 | 菜单 | `30116` |
| `PERM-011` | `edu:schedule:query` | 排课计划 | 菜单 | `30117` |
| `PERM-012` | `edu:reservation:query` | 约课管理 | 菜单 | `30118` |
| `PERM-013` | `edu:tutoring:query` | 私教约课 | 菜单 | `30119` |
| `PERM-014` | `edu:order:query` | 订单管理 | 菜单 | `30121` |
| `PERM-015` | `edu:payment:query` | 收款管理 | 菜单 | `30122` |
| `PERM-016` | `edu:refund:query` | 退费管理 | 菜单 | `30123` |
| `PERM-017` | `edu:account:query` | 课时账户 | 菜单 | `30124` |
| `PERM-018` | `edu:reconcile:query` | 课时对账 | 菜单 | `30125` |
| `PERM-019` | `edu:stat:query` | 经营汇总 | 菜单 | `30131` |
| `PERM-020` | `edu:stat:finance` | 财务数据 | 菜单 | `30132` |
| `PERM-021` | `edu:config:query` | 教育设置 | 菜单 | `30141` |
| `PERM-022` | `edu:student:assign` | 分配 | 按钮 | `30201` |
| `PERM-023` | `edu:student:claim` | 领取 | 按钮 | `30202` |
| `PERM-024` | `edu:follow-up:create` | 新增 | 按钮 | `30203` |
| `PERM-025` | `edu:follow-up:delete` | 删除 | 按钮 | `30204` |
| `PERM-026` | `edu:follow-up:update` | 修改 | 按钮 | `30205` |
| `PERM-027` | `edu:trial:create` | 新增 | 按钮 | `30206` |
| `PERM-028` | `edu:trial:delete` | 删除 | 按钮 | `30207` |
| `PERM-029` | `edu:trial:update` | 修改 | 按钮 | `30208` |
| `PERM-030` | `edu:student:create` | 新增 | 按钮 | `30209` |
| `PERM-031` | `edu:student:delete` | 删除 | 按钮 | `30210` |
| `PERM-032` | `edu:student:export` | 导出 | 按钮 | `30211` |
| `PERM-033` | `edu:student:import` | 导入 | 按钮 | `30212` |
| `PERM-034` | `edu:student:status` | 状态变更 | 按钮 | `30213` |
| `PERM-035` | `edu:student:update` | 修改 | 按钮 | `30214` |
| `PERM-036` | `edu:course:create` | 新增 | 按钮 | `30215` |
| `PERM-037` | `edu:course:delete` | 删除 | 按钮 | `30216` |
| `PERM-038` | `edu:course:price:create` | 新增 | 按钮 | `30217` |
| `PERM-039` | `edu:course:price:delete` | 删除 | 按钮 | `30218` |
| `PERM-040` | `edu:course:price:update` | 修改 | 按钮 | `30219` |
| `PERM-041` | `edu:course:update` | 修改 | 按钮 | `30220` |
| `PERM-042` | `edu:class:create` | 新增 | 按钮 | `30221` |
| `PERM-043` | `edu:class:delete` | 删除 | 按钮 | `30222` |
| `PERM-044` | `edu:class:update` | 修改 | 按钮 | `30223` |
| `PERM-045` | `edu:lesson:create` | 新增 | 按钮 | `30224` |
| `PERM-046` | `edu:lesson:delete` | 删除 | 按钮 | `30225` |
| `PERM-047` | `edu:lesson:update` | 修改 | 按钮 | `30226` |
| `PERM-048` | `edu:attendance:check` | 点名 | 按钮 | `30227` |
| `PERM-049` | `edu:attendance:revoke` | 撤销 | 按钮 | `30228` |
| `PERM-050` | `edu:attendance:update` | 修改 | 按钮 | `30229` |
| `PERM-051` | `edu:reservation:update` | 修改 | 按钮 | `30230` |
| `PERM-052` | `edu:teacher:create` | 新增 | 按钮 | `30231` |
| `PERM-053` | `edu:teacher:delete` | 删除 | 按钮 | `30232` |
| `PERM-054` | `edu:teacher:update` | 修改 | 按钮 | `30233` |
| `PERM-055` | `edu:schedule:create` | 新增 | 按钮 | `30234` |
| `PERM-056` | `edu:schedule:delete` | 删除 | 按钮 | `30235` |
| `PERM-057` | `edu:schedule:update` | 修改 | 按钮 | `30236` |
| `PERM-058` | `edu:reservation:approve` | approve | 按钮 | `30237` |
| `PERM-059` | `edu:tutoring:update` | 修改 | 按钮 | `30238` |
| `PERM-060` | `edu:order:create` | 新增 | 按钮 | `30239` |
| `PERM-061` | `edu:order:delete` | 删除 | 按钮 | `30240` |
| `PERM-062` | `edu:order:export` | 导出 | 按钮 | `30241` |
| `PERM-063` | `edu:order:update` | 修改 | 按钮 | `30242` |
| `PERM-064` | `edu:payment:create` | 新增 | 按钮 | `30243` |
| `PERM-065` | `edu:refund:cancel` | 取消 | 按钮 | `30244` |
| `PERM-066` | `edu:refund:confirm` | 确认 | 按钮 | `30245` |
| `PERM-067` | `edu:refund:create` | 新增 | 按钮 | `30246` |
| `PERM-068` | `edu:account:adjust` | 调整 | 按钮 | `30247` |
| `PERM-069` | `edu:account:export` | 导出 | 按钮 | `30248` |
| `PERM-070` | `edu:account:freeze` | 冻结 | 按钮 | `30249` |
| `PERM-071` | `edu:account:unfreeze` | 解冻 | 按钮 | `30250` |
| `PERM-072` | `edu:reconcile:confirm` | 确认 | 按钮 | `30251` |
| `PERM-073` | `edu:reconcile:export` | 导出 | 按钮 | `30252` |
| `PERM-074` | `edu:reconcile:generate` | 生成 | 按钮 | `30253` |
| `PERM-075` | `edu:reconcile:lock` | 锁定 | 按钮 | `30254` |
| `PERM-076` | `edu:config:update` | 修改 | 按钮 | `30255` |
| `PERM-077` | `edu:holiday:query` | 节假日维护 | 菜单 | `30142` |
| `PERM-078` | `edu:holiday:update` | 修改 | 按钮 | `30256` |
| `PERM-079` | `edu:homework:query` | 课后作业 | 菜单 | `30143` |
| `PERM-080` | `edu:homework:publish` | 布置 / 修改 / 发布 / 撤回 / 删除作业 | 按钮 | `30257` |
| `PERM-081` | `edu:homework:record` | 登记与批改作业 | 按钮 | `30258` |

## 角色矩阵

5 个预置角色由租户开通初始化创建（本轮只登记，见 `../11-setting/prd.md` §9）：`edu_principal` 校长、`edu_consultant` 顾问、`edu_academic` 教务、`edu_teacher` 老师、`edu_finance` 财务。写权限按「页面负责人」收窄：销售类写权限只给校长与顾问，财务类只给校长与财务，教务类给校长、教务、老师（老师仅点名）。

| 页面权限码 | 可见角色 |
|---|---|
| `edu:student:pool:query` | 校长/顾问 |
| `edu:follow-up:query` | 校长/顾问 |
| `edu:trial:query` | 校长/顾问/教务 |
| `edu:warning:query` | 校长/顾问（P1 页面，本轮无接口） |
| `edu:student:query` | 校长/顾问/教务/老师 |
| `edu:course:query` | 全部 |
| `edu:class:query` | 校长/教务/老师 |
| `edu:lesson:query` | 校长/教务/老师 |
| `edu:attendance:query` | 校长/教务/老师 |
| `edu:teacher:query` | 校长/教务 |
| `edu:order:query` | 校长/顾问/财务 |
| `edu:payment:query` | 校长/财务 |
| `edu:refund:query` | 校长/财务 |
| `edu:account:query` | 校长/教务/财务 |
| `edu:reconcile:query` | 校长/财务 |
| `edu:config:query` | 校长 |
| `edu:holiday:query` | 校长/教务 |
| `edu:stat:query` | 校长/财务 |
| `edu:reservation:query` | 校长/教务/顾问 |
| `edu:reservation:approve` | 校长/教务 |
| `edu:tutoring:query` | 校长/教务/顾问 |
| `edu:stat:finance` | 校长/财务（P1 页面，本轮无接口） |
| `edu:holiday:update` | 校长/教务 |
| `edu:homework:query` | 校长/教务/老师 |
| `edu:homework:publish` | 校长/教务 |
| `edu:homework:record` | 校长/教务/老师 |

> 说明：`edu:warning:query`（PERM-004）、`edu:stat:finance`（PERM-020） 只绑菜单、不对应接口（页面 P1 或由其他接口聚合），仅用于控制菜单可见性；其余 79 个权限点均在 `API-` 契约中引用。写权限 `edu:holiday:update` 给校长/教务；`edu:homework:publish` 给校长/教务，`edu:homework:record` 给校长/教务/老师（`D-49`）——老师可登记已交与批改，但不能布置、发布、撤回、删除作业。
