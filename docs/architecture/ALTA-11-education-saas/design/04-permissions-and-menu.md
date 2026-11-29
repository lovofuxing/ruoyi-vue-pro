# 04 · 权限点与菜单

## 1. 权限模型

- 复用 yudao RBAC：`system_role` ← `system_role_menu` → `system_menu`；用户多角色并集。
- 权限点写在 `system_menu.permission`（`type=3` 按钮），格式 `edu:<实体>:<动作>`。
- 接口侧 `@PreAuthorize("@ss.hasPermission('edu:student:create')")`，**每个 edu 接口必须有**。
- 数据范围：首发**不用** `DeptDataPermissionRule`（教育机构按「跟进人/学管师」归属，不按部门），顾问只能看自己名下学员的规则通过 **业务层过滤** 实现（D-03）。

## 2. 六个内置角色

| 角色 code | 名称 | 定位 |
|---|---|---|
| `edu_principal` | 校长/机构负责人 | 全量查看 + 全部配置 |
| `edu_consultant` | 课程顾问 | 线索、试听、订单；只能看自己名下学员 |
| `edu_academic` | 教务/学管师 | 班级、排课、点名、课时、退费申请 |
| `edu_teacher` | 老师 | 自己的课表与点名 |
| `edu_finance` | 财务 | 收款、退费确认、对账 |
| `tenant_admin` | 租户管理员（框架内置） | 全部 + 用户角色菜单 |

## 2.1 权限点登记表（`PERM-001` – `PERM-067`）

编号来源：`design/sql/V2__edu_menu_seed.sql` 中 `system_menu.permission` 列去重后按菜单 id 升序编号，共 **67** 个权限点，连续不跳号。每个新接口都必须引用本表中的某一个编号；新增权限点必须同时改本表、V2 种子与 §3 矩阵，三处不一致视为未定稿。

| 编号 | 权限码 | 名称 | 类型 | 菜单 id |
|---|---|---|---|---|
| PERM-001 | `edu:stat:query` | 工作台 | 菜单 | 30101 |
| PERM-002 | `edu:student:query` | 学员管理 | 菜单 | 30102 |
| PERM-003 | `edu:dict:query` | 数据字典 | 菜单 | 30113 |
| PERM-004 | `edu:follow-up:query` | 跟进记录 | 菜单 | 30120 |
| PERM-005 | `edu:trial:query` | 试听管理 | 菜单 | 30130 |
| PERM-006 | `edu:teacher:query` | 老师管理 | 菜单 | 30140 |
| PERM-007 | `edu:course:query` | 课程管理 | 菜单 | 30150 |
| PERM-008 | `edu:class:query` | 班级管理 | 菜单 | 30160 |
| PERM-009 | `edu:lesson:query` | 排课管理 | 菜单 | 30170 |
| PERM-010 | `edu:attendance:query` | 点名管理 | 菜单 | 30180 |
| PERM-011 | `edu:account:query` | 课时账户 | 菜单 | 30190 |
| PERM-012 | `edu:order:query` | 订单管理 | 菜单 | 30200 |
| PERM-013 | `edu:payment:query` | 收款管理 | 菜单 | 30210 |
| PERM-014 | `edu:refund:query` | 退费管理 | 菜单 | 30220 |
| PERM-015 | `edu:reconcile:query` | 课时对账 | 菜单 | 30230 |
| PERM-016 | `edu:config:query` | 教育配置 | 菜单 | 30240 |
| PERM-017 | `edu:student:create` | 学员新增 | 按钮 | 30103 |
| PERM-018 | `edu:student:update` | 学员编辑 | 按钮 | 30104 |
| PERM-019 | `edu:student:delete` | 学员删除 | 按钮 | 30105 |
| PERM-020 | `edu:student:export` | 学员导出 | 按钮 | 30106 |
| PERM-021 | `edu:student:import` | 学员导入 | 按钮 | 30107 |
| PERM-022 | `edu:student:assign` | 学员分配 | 按钮 | 30108 |
| PERM-023 | `edu:student:sensitive` | 学员敏感信息 | 按钮 | 30109 |
| PERM-024 | `edu:student:pool:query` | 公有池查看 | 按钮 | 30110 |
| PERM-025 | `edu:student:claim` | 领取学员 | 按钮 | 30111 |
| PERM-026 | `edu:student:status` | 修改学员状态 | 按钮 | 30112 |
| PERM-027 | `edu:dict:update` | 字典维护 | 按钮 | 30114 |
| PERM-028 | `edu:follow-up:create` | 跟进新增 | 按钮 | 30121 |
| PERM-029 | `edu:follow-up:update` | 跟进编辑 | 按钮 | 30122 |
| PERM-030 | `edu:follow-up:delete` | 跟进删除 | 按钮 | 30123 |
| PERM-031 | `edu:trial:create` | 试听新增 | 按钮 | 30131 |
| PERM-032 | `edu:trial:update` | 试听编辑 | 按钮 | 30132 |
| PERM-033 | `edu:trial:delete` | 试听删除 | 按钮 | 30133 |
| PERM-034 | `edu:teacher:create` | 老师新增 | 按钮 | 30141 |
| PERM-035 | `edu:teacher:update` | 老师编辑 | 按钮 | 30142 |
| PERM-036 | `edu:teacher:delete` | 老师删除 | 按钮 | 30143 |
| PERM-037 | `edu:teacher:sensitive` | 老师敏感信息 | 按钮 | 30144 |
| PERM-038 | `edu:course:create` | 课程新增 | 按钮 | 30151 |
| PERM-039 | `edu:course:update` | 课程编辑 | 按钮 | 30152 |
| PERM-040 | `edu:course:delete` | 课程删除 | 按钮 | 30153 |
| PERM-041 | `edu:class:create` | 班级新增 | 按钮 | 30161 |
| PERM-042 | `edu:class:update` | 班级编辑 | 按钮 | 30162 |
| PERM-043 | `edu:class:delete` | 班级删除 | 按钮 | 30163 |
| PERM-044 | `edu:lesson:create` | 排课新增 | 按钮 | 30171 |
| PERM-045 | `edu:lesson:update` | 排课编辑 | 按钮 | 30172 |
| PERM-046 | `edu:lesson:delete` | 排课删除 | 按钮 | 30173 |
| PERM-047 | `edu:attendance:check` | 点名操作 | 按钮 | 30181 |
| PERM-048 | `edu:attendance:update` | 改点名状态 | 按钮 | 30182 |
| PERM-049 | `edu:attendance:revoke` | 撤销点名 | 按钮 | 30183 |
| PERM-050 | `edu:account:adjust` | 手工调整课时 | 按钮 | 30191 |
| PERM-051 | `edu:account:freeze` | 冻结解冻 | 按钮 | 30192 |
| PERM-052 | `edu:order:create` | 订单新增 | 按钮 | 30201 |
| PERM-053 | `edu:order:update` | 订单编辑 | 按钮 | 30202 |
| PERM-054 | `edu:order:delete` | 订单删除 | 按钮 | 30203 |
| PERM-055 | `edu:order:export` | 订单导出 | 按钮 | 30204 |
| PERM-056 | `edu:order:internal` | 订单对内备注 | 按钮 | 30205 |
| PERM-057 | `edu:order:attachment` | 订单附件 | 按钮 | 30206 |
| PERM-058 | `edu:payment:create` | 收款登记 | 按钮 | 30211 |
| PERM-059 | `edu:refund:create` | 退费申请 | 按钮 | 30221 |
| PERM-060 | `edu:refund:confirm` | 退费确认 | 按钮 | 30222 |
| PERM-061 | `edu:refund:cancel` | 退费撤销 | 按钮 | 30223 |
| PERM-062 | `edu:reconcile:generate` | 生成对账 | 按钮 | 30231 |
| PERM-063 | `edu:reconcile:confirm` | 确认对账 | 按钮 | 30232 |
| PERM-064 | `edu:reconcile:lock` | 锁定对账 | 按钮 | 30233 |
| PERM-065 | `edu:reconcile:export` | 导出对账 | 按钮 | 30234 |
| PERM-066 | `edu:config:update` | 保存配置 | 按钮 | 30241 |
| PERM-067 | `edu:config:expire` | 手动过期 | 按钮 | 30242 |

## 3. 角色 × 权限矩阵

> 矩阵按权限组书写（`a / b` 表示两个独立权限点，`*` 表示该前缀下的全部权限点）；每个权限点的唯一编号见 §2.1。

| 权限 | 校长 | 顾问 | 教务 | 老师 | 财务 |
|---|:--:|:--:|:--:|:--:|:--:|
| `edu:student:query` | ✓ | ✓（仅名下） | ✓ | — | ✓ |
| `edu:student:create` | ✓ | ✓ | ✓ | — | — |
| `edu:student:update` | ✓ | ✓（仅名下） | ✓ | — | — |
| `edu:student:delete` | ✓ | — | — | — | — |
| `edu:student:assign` | ✓ | — | ✓ | — | — |
| `edu:student:status` | ✓ | ✓（仅名下） | ✓ | — | — |
| `edu:student:sensitive` | ✓ | ✓（仅名下） | ✓ | — | ✓ |
| `edu:student:pool:query` | ✓ | ✓ | ✓ | — | — |
| `edu:student:claim` | ✓ | ✓ | ✓ | — | — |
| `edu:student:import` / `export` | ✓ | — | ✓ | — | ✓ |
| `edu:follow-up:*`（增改查删） | ✓ | ✓ | ✓ | — | — |
| `edu:trial:*` | ✓ | ✓ | ✓ | — | — |
| `edu:teacher:query` | ✓ | ✓ | ✓ | ✓ | — |
| `edu:teacher:create/update/delete` | ✓ | — | ✓ | — | — |
| `edu:teacher:sensitive` | ✓ | — | ✓ | — | — |
| `edu:course:query` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `edu:course:create/update/delete` | ✓ | — | ✓ | — | — |
| `edu:class:query` | ✓ | ✓ | ✓ | ✓（自己班） | — |
| `edu:class:create/update/delete` | ✓ | — | ✓ | — | — |
| `edu:lesson:query` | ✓ | ✓ | ✓ | ✓（自己课） | — |
| `edu:lesson:create/update/delete` | ✓ | — | ✓ | — | — |
| `edu:attendance:query` | ✓ | ✓ | ✓ | ✓（自己课） | — |
| `edu:attendance:check` | ✓ | — | ✓ | ✓（自己课） | — |
| `edu:attendance:update` | ✓ | — | ✓ | ✓（当次） | — |
| `edu:attendance:revoke` | ✓ | — | ✓ | — | — |
| `edu:account:query` | ✓ | ✓ | ✓ | — | ✓ |
| `edu:account:adjust` | ✓ | — | ✓ | — | — |
| `edu:account:freeze` | ✓ | — | — | — | ✓ |
| `edu:order:query` | ✓ | ✓（仅名下） | ✓ | — | ✓ |
| `edu:order:create` | ✓ | ✓ | ✓ | — | — |
| `edu:order:update/delete/cancel` | ✓ | ✓（仅待收款） | — | — | — |
| `edu:order:internal` | ✓ | — | ✓ | — | ✓ |
| `edu:order:attachment` | ✓ | ✓ | ✓ | — | ✓ |
| `edu:order:export` | ✓ | — | — | — | ✓ |
| `edu:payment:create` | ✓ | ✓ | ✓ | — | ✓ |
| `edu:payment:query` | ✓ | ✓ | ✓ | — | ✓ |
| `edu:refund:query` | ✓ | ✓ | ✓ | — | ✓ |
| `edu:refund:create` | ✓ | — | ✓ | — | — |
| `edu:refund:confirm` | ✓ | — | — | — | ✓ |
| `edu:refund:cancel` | ✓ | — | — | — | ✓ |
| `edu:reconcile:query/export` | ✓ | — | ✓ | — | ✓ |
| `edu:reconcile:generate` | ✓ | — | ✓ | — | ✓ |
| `edu:reconcile:confirm/lock` | ✓ | — | — | — | ✓ |
| `edu:config:query` | ✓ | — | ✓ | — | — |
| `edu:dict:query` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `edu:dict:update` | ✓ | — | — | — | — |
| `edu:config:update` | ✓ | — | — | — | — |
| `edu:config:expire` | ✓ | — | — | — | — |
| `edu:stat:query` | ✓ | ✓（仅自己业绩） | ✓ | — | ✓ |

> 「仅名下 / 自己班 / 自己课」= 业务层过滤，非权限点差异；实现方式见 D-03。

## 4. 菜单树

一级目录 `/edu`（教育管理），挂在根下；表内 ID 预留 30100-30199，避开上游已用段。

| ID | 父 | 名称 | type | path | component | permission | 可见 |
|---|---|---|---|---|---|---|---|
| 30100 | 0 | 教育管理 | 1 目录 | `/edu` | — | — | ✓ |
| 30101 | 30100 | 工作台 | 2 菜单 | `dashboard` | `edu/dashboard/index` | `edu:stat:query` | ✓ |
| 30113 | 30100 | 数据字典 | 2 菜单 | `dict` | `edu/dict/index` | `edu:dict:query` | ✓ |
| 30114 | 30113 | 字典维护 | 3 按钮 | — | — | `edu:dict:update` | — |
| 30102 | 30100 | 学员管理 | 2 菜单 | `student` | `edu/student/index` | `edu:student:query` | ✓ |
| 30103 | 30102 | 学员新增 | 3 按钮 | — | — | `edu:student:create` | — |
| 30104 | 30102 | 学员编辑 | 3 按钮 | — | — | `edu:student:update` | — |
| 30105 | 30102 | 学员删除 | 3 按钮 | — | — | `edu:student:delete` | — |
| 30106 | 30102 | 学员导出 | 3 按钮 | — | — | `edu:student:export` | — |
| 30107 | 30102 | 学员导入 | 3 按钮 | — | — | `edu:student:import` | — |
| 30108 | 30102 | 学员分配 | 3 按钮 | — | — | `edu:student:assign` | — |
| 30109 | 30102 | 敏感信息 | 3 按钮 | — | — | `edu:student:sensitive` | — |
| 30110 | 30102 | 公有池 | 3 按钮 | — | — | `edu:student:pool:query` | — |
| 30111 | 30102 | 领取学员 | 3 按钮 | — | — | `edu:student:claim` | — |
| 30112 | 30102 | 改状态 | 3 按钮 | — | — | `edu:student:status` | — |
| 30120 | 30100 | 跟进记录 | 2 菜单 | `follow-up` | `edu/follow-up/index` | `edu:follow-up:query` | ✓ |
| 30121 | 30120 | 跟进新增 | 3 按钮 | — | — | `edu:follow-up:create` | — |
| 30122 | 30120 | 跟进编辑 | 3 按钮 | — | — | `edu:follow-up:update` | — |
| 30123 | 30120 | 跟进删除 | 3 按钮 | — | — | `edu:follow-up:delete` | — |
| 30130 | 30100 | 试听管理 | 2 菜单 | `trial` | `edu/trial/index` | `edu:trial:query` | ✓ |
| 30131 | 30130 | 试听新增 | 3 按钮 | — | — | `edu:trial:create` | — |
| 30132 | 30130 | 试听编辑 | 3 按钮 | — | — | `edu:trial:update` | — |
| 30133 | 30130 | 试听删除 | 3 按钮 | — | — | `edu:trial:delete` | — |
| 30140 | 30100 | 老师管理 | 2 菜单 | `teacher` | `edu/teacher/index` | `edu:teacher:query` | ✓ |
| 30141 | 30140 | 老师新增 | 3 按钮 | — | — | `edu:teacher:create` | — |
| 30142 | 30140 | 老师编辑 | 3 按钮 | — | — | `edu:teacher:update` | — |
| 30143 | 30140 | 老师删除 | 3 按钮 | — | — | `edu:teacher:delete` | — |
| 30150 | 30100 | 课程管理 | 2 菜单 | `course` | `edu/course/index` | `edu:course:query` | ✓ |
| 30151 | 30150 | 课程新增 | 3 按钮 | — | — | `edu:course:create` | — |
| 30152 | 30150 | 课程编辑 | 3 按钮 | — | — | `edu:course:update` | — |
| 30153 | 30150 | 课程删除 | 3 按钮 | — | — | `edu:course:delete` | — |
| 30160 | 30100 | 班级管理 | 2 菜单 | `class` | `edu/class/index` | `edu:class:query` | ✓ |
| 30161 | 30160 | 班级新增 | 3 按钮 | — | — | `edu:class:create` | — |
| 30162 | 30160 | 班级编辑 | 3 按钮 | — | — | `edu:class:update` | — |
| 30163 | 30160 | 班级删除 | 3 按钮 | — | — | `edu:class:delete` | — |
| 30170 | 30100 | 排课管理 | 2 菜单 | `lesson` | `edu/lesson/index` | `edu:lesson:query` | ✓ |
| 30171 | 30170 | 排课新增 | 3 按钮 | — | — | `edu:lesson:create` | — |
| 30172 | 30170 | 排课编辑 | 3 按钮 | — | — | `edu:lesson:update` | — |
| 30173 | 30170 | 排课删除 | 3 按钮 | — | — | `edu:lesson:delete` | — |
| 30180 | 30100 | 点名 | 2 菜单 | `attendance` | `edu/attendance/index` | `edu:attendance:query` | ✓ |
| 30181 | 30180 | 点名操作 | 3 按钮 | — | — | `edu:attendance:check` | — |
| 30182 | 30180 | 改点名状态 | 3 按钮 | — | — | `edu:attendance:update` | — |
| 30183 | 30180 | 撤销点名 | 3 按钮 | — | — | `edu:attendance:revoke` | — |
| 30190 | 30100 | 课时账户 | 2 菜单 | `account` | `edu/account/index` | `edu:account:query` | ✓ |
| 30191 | 30190 | 手工调整 | 3 按钮 | — | — | `edu:account:adjust` | — |
| 30192 | 30190 | 冻结/解冻 | 3 按钮 | — | — | `edu:account:freeze` | — |

> 订单/收款/退费/对账/配置/统计的菜单项在 30200-30299 段（预算另留一段，避免与上表混排）：

| ID | 父 | 名称 | type | path | component | permission |
|---|---|---|---|---|---|---|
| 30200 | 30100 | 订单管理 | 2 | `order` | `edu/order/index` | `edu:order:query` |
| 30201-30207 | 30200 | 新增/编辑/删除/取消/导出/对内备注/附件 | 3 | — | — | `edu:order:create` 等 |
| 30210 | 30100 | 收款管理 | 2 | `payment` | `edu/payment/index` | `edu:payment:query` |
| 30211 | 30210 | 收款登记 | 3 | — | — | `edu:payment:create` |
| 30220 | 30100 | 退费管理 | 2 | `refund` | `edu/refund/index` | `edu:refund:query` |
| 30221-30224 | 30220 | 申请/确认/撤销/试算 | 3 | — | — | `edu:refund:create` 等 |
| 30230 | 30100 | 课时对账 | 2 | `reconcile` | `edu/reconcile/index` | `edu:reconcile:query` |
| 30231-30235 | 30230 | 生成/确认/锁定/导出/快照 | 3 | — | — | `edu:reconcile:generate` 等 |
| 30240 | 30100 | 教育配置 | 2 | `config` | `edu/config/index` | `edu:config:query` |
| 30241 | 30240 | 保存配置 | 3 | — | — | `edu:config:update` |
| 30242 | 30240 | 手动过期 | 3 | — | — | `edu:config:expire` |

隐藏路由（`visible=0`，不进菜单栏但可跳转）：

| ID | 名称 | path | component |
|---|---|---|---|
| 30290 | 学员详情 | `student/detail/:id` | `edu/student/detail` |
| 30291 | 订单开单 | `order/create` | `edu/order/create` |
| 30292 | 订单详情 | `order/detail/:id` | `edu/order/detail` |
| 30293 | 点名页 | `attendance/check/:lessonId` | `edu/attendance/check` |
| 30294 | 对账详情 | `reconcile/detail/:period` | `edu/reconcile/detail` |

## 5. 菜单与套餐

- `system_menu` 是**全局表**，没有 `tenant_id`。新菜单插入后，所有租户共享定义。
- 能否看见由 `system_tenant_package.menu_ids` 决定：套餐未包含的菜单，该套餐下租户的 `TENANT_ADMIN` 看不到。
- **改套餐会重写该套餐下所有租户的 `TENANT_ADMIN` 角色菜单**（`TenantPackageServiceImpl.java:63-65`）。因此种子脚本只插菜单，套餐勾选由运营在管理端操作或单独脚本，避免误伤存量租户。
- 教育角色（`edu_principal` 等）是**租户内角色**，由开通初始化创建：管理端调用 `API-123 POST /edu/tenant/init`，`EduTenantInitService` 按 `(tenant_id, code)` 幂等插入 5 个角色并授权，漏调由 `eduTenantInitRepairJob` 每日补偿；种子 SQL 只建 `system_menu`，不建角色（见 D-13 与 `design/07-tenant-provisioning.md` §2.1）。

## 6. 权限实现检查项

- [ ] `yudao-module-edu` 每个 `@*Mapping` 方法都有 `@PreAuthorize`
- [ ] 权限字符串与本文档、菜单种子 SQL 三处一致
- [ ] 「仅名下」过滤在 Service 层用 `track_user_id = 当前用户`，不是靠前端隐藏
- [ ] 老师只能点自己课的校验在 `AttendanceServiceImpl` 内做（`lesson.teacher_id == 当前用户关联的 teacher.id`）
- [ ] 敏感字段脱敏在 VO 组装时做，不依赖前端
- [ ] 导出接口单独权限（不复用 query）
