# 07 · 租户开通初始化（D-13 落地）

> 审查意见第 10 条：原设计把「教育角色从哪来」「默认配置怎么来」推给 D-02，而 D-02 讲的是跨校区，导致新租户开通后没有可执行约定。
> 本文把开通流程写成**可执行契约**。

## 1. 问题

yudao 建租户（`TenantServiceImpl.java:100-121`）只做三件事：插 `system_tenant` → 建 `TENANT_ADMIN` 角色并按套餐授权 → 建管理员账号。**没有任何业务初始化**。

后果：新租户管理员登录后，`/edu` 菜单在（菜单是全局表），但：

- 没有 `edu_principal` 等 5 个教育角色 → 无法分配岗位权限；
- 没有 `edu_tenant_config` → 代码得靠默认值兜底，页面改不了；
- 没有 `edu_dict_*` → 所有下拉为空，学员建不出来。

## 2. 设计

### 2.1 不改框架，加事件监听

```java
// yudao-module-edu/.../framework/tenant/EduTenantInitListener.java
@Component
public class EduTenantInitListener {
    @EventListener
    public void onTenantCreated(TenantCreatedEvent event) {
        TenantUtils.execute(event.getTenantId(),
            () -> eduTenantInitService.init(event.getTenantId()));
    }
}
```

- `TenantCreatedEvent` 由 system 模块在 `TenantServiceImpl#createTenant` 事务提交后发布（**实现子票需在 system 模块新增一个事件类，属于「新增」不属「改契约」**；若审查认为不可接受，退化方案见 §5）。
- 监听器 `@Async` 不开启：初始化必须与开通同事务语义，失败要能回滚租户创建（或至少告警）。

### 2.2 四步初始化（幂等）

```java
@Transactional(rollbackFor = Exception.class)
public InitResult init(Long tenantId) {
    // 1. 角色：5 个教育角色，按 code 查，存在跳过
    // 2. 授权：按 04 §3 矩阵写 system_role_menu
    // 3. 配置：17 项 edu_tenant_config，ON DUPLICATE 不覆盖
    // 4. 字典：8 类型 + 54 项 edu_dict_*
}
```

| 步骤 | 表 | 幂等键 | 已存在时 |
|---|---|---|---|
| 1 角色 | `system_role` | `(tenant_id, code)` | 跳过，不覆盖名称/排序 |
| 2 授权 | `system_role_menu` | `(role_id, menu_id)` | 跳过（`INSERT IGNORE`） |
| 3 配置 | `edu_tenant_config` | `(tenant_id, config_key)` | **不覆盖 value**（租户改过的保留） |
| 4 字典 | `edu_dict_type` / `edu_dict_data` | `(tenant_id, type)` / `(tenant_id, dict_type, value)` | 不覆盖 label/sort（租户改过的保留） |

### 2.3 角色与权限来源

角色 code 与权限点**唯一来源**是 `design/04-permissions-and-menu.md` §2/§3。实现时写成常量类：

```java
public interface EduRoleEnum {
    String PRINCIPAL = "edu_principal";   // 校长
    String CONSULTANT = "edu_consultant"; // 课程顾问
    String ACADEMIC = "edu_academic";     // 教务
    String TEACHER = "edu_teacher";       // 老师
    String FINANCE = "edu_finance";       // 财务
}
```

授权矩阵用一张静态 `Map<String, Set<String>>`（角色 → 权限串集合），`system_menu` 里查不到对应 `permission` 的项**直接报错**（防止文档与种子漂移）。

### 2.4 菜单可见性

- `system_menu` 是全局表，`V2__edu_menu_seed.sql` 全局执行一次即可。
- 租户能否看见由 `system_tenant_package.menu_ids` 决定：运营在「租户套餐」勾选教育菜单。
- **不在初始化里改套餐**（会重写该套餐下所有租户的 `TENANT_ADMIN` 菜单，见 `TenantPackageServiceImpl.java:63-65`）。

## 3. 验收

```bash
# 1) 建租户（管理端或 API）
# 2) 重复初始化 3 次
for i in 1 2 3; do
  curl -X POST "$BASE/admin-api/edu/tenant/init" \
       -H "tenant-id: $TENANT" -H "Authorization: Bearer $TOKEN"
done
```

断言：

| 编号 | 断言 |
|---|---|
| P1 | 第 1 次返回 `roleCreated=5, configCreated=17, dictTypeCreated=8, dictItemCreated=54` |
| P2 | 第 2、3 次返回 `roleCreated=0, configCreated=0`（全部 skipped），库表行数不翻倍 |
| P3 | 手工把 `attendance.absent.deduct` 改成 `false` 后再初始化，值仍为 `false` |
| P4 | 新租户管理员登录，侧边栏 16 个可见教育菜单全部可点开，无白屏 |
| P5 | 租户 A 新增字典项「公众号」，租户 B 的下拉里**看不到** |
| P6 | 初始化失败（如故意造重复 code 冲突）时整事务回滚，不留半套角色 |

## 4. 存量租户

已存在的租户（本设计上线前建的）执行一次 `POST /edu/tenant/init` 即可补齐；管理端提供一个「初始化教育能力」按钮，权限 `edu:config:update`。

## 5. 退化方案（若审查不允许动 system 模块）

| 方案 | 做法 | 取舍 |
|---|---|---|
| A（推荐） | system 模块发 `TenantCreatedEvent` | 零侵入业务逻辑；只新增一个事件类 |
| B | 管理端开通后手动点「初始化教育能力」 | 完全不动 system；依赖人工不漏 |
| C | 定时任务扫描「无 edu 角色的租户」自动补 | 无需人工；但有延迟、易与手工操作打架 |

当前按 A 设计；若 A 被否，退 B（接口已具备，见 `design/03-api-contract.md` §2.17）。

## 6. 附录 · 租户开通初始化清单（本轮只登记，不实现）

**状态：P1 实现，本轮设计不动手。** 本清单是 `EduTenantInitService` 的实现验收依据，实现子票按此逐行落库；本轮只登记数量与幂等键，不写代码、不执行 SQL。

| # | 项 | 目标表 | 数量 | 幂等键 |
|---|---|---|---|---|
| 1 | 预置角色 | `system_role` | 5 个（`edu_principal` / `edu_consultant` / `edu_academic` / `edu_teacher` / `edu_finance`） | `(tenant_id, code)` |
| 2 | 角色-菜单授权 | `system_role_menu` | 按 `design/04-permissions-and-menu.md` §3 矩阵 | `(role_id, menu_id)` |
| 3 | 租户配置 | `edu_tenant_config` | 17 项默认值（`design/05-config-and-nfr.md` §3） | `(tenant_id, config_key)` |
| 4 | 字典类型 | `edu_dict_type` | 8 个 | `(tenant_id, type)` |
| 5 | 字典项 | `edu_dict_data` | 54 条 | `(tenant_id, dict_type, value)` |
| 6 | 菜单 | `system_menu` | 1 目录 + 21 菜单（16 可见 + 5 隐藏）+ 51 按钮 = 73 行（`design/sql/V2__edu_menu_seed.sql`） | 主键 `id` |
| 7 | 管理员账号 | — | 由框架 `TenantServiceImpl` 开通流程创建，不重复做 | `(tenant_id, username)` |

初始化规则：

1. **已存在不覆盖**：租户改过的配置值、字典 `label`/`sort`、角色权限一律保留，只补缺失项。
2. **整体事务**：任一步失败全部回滚，不留半套角色或半套菜单；重试从第 1 步重新执行，结果仍幂等。
3. **执行上下文**：初始化必须 `TenantUtils.execute(tenantId, ...)` 内执行，否则 `TenantLineInnerInterceptor` 会写入调用方（平台）租户。
4. **可观测**：返回 `roleCreated / roleSkipped / menuGranted / configCreated / dictTypeCreated / dictItemCreated` 六个计数，任一次调用都可核对（验收 P1/P2）。
