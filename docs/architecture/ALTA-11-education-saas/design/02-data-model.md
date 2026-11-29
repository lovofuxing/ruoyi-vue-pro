# 02 · 数据模型与迁移

## 1. ER 总览

```mermaid
erDiagram
  EDU_STUDENT ||--o{ EDU_STUDENT_GUARDIAN : has
  EDU_STUDENT ||--o{ EDU_FOLLOW_UP : has
  EDU_STUDENT ||--o{ EDU_TRIAL : has
  EDU_STUDENT ||--o{ EDU_CLASS_STUDENT : joins
  EDU_CLASS ||--o{ EDU_CLASS_STUDENT : contains
  EDU_COURSE ||--o{ EDU_CLASS : has
  EDU_CLASS ||--o{ EDU_LESSON : schedules
  EDU_LESSON ||--o{ EDU_ATTENDANCE : records
  EDU_STUDENT ||--o{ EDU_ATTENDANCE : attends
  EDU_STUDENT ||--o{ EDU_ORDER : places
  EDU_ORDER ||--o{ EDU_ORDER_ITEM : contains
  EDU_ORDER ||--o{ EDU_PAYMENT : paid_by
  EDU_ORDER ||--o{ EDU_REFUND : refunded_by
  EDU_ORDER_ITEM ||--o| EDU_STUDENT_COURSE : generates
  EDU_STUDENT_COURSE ||--o{ EDU_LESSON_CONSUME : ledger
  EDU_ATTENDANCE ||--o| EDU_LESSON_CONSUME : triggers
  EDU_TEACHER ||--o{ EDU_CLASS : teaches
  EDU_TEACHER ||--o{ EDU_LESSON : teaches
```

（渲染省略了 `edu_reconcile_*` 与 `edu_tenant_config`，二者无外键关系。）

## 2. 表清单（22 张）

| 编号 | 表 | 说明 | 租户 | 预估量级 | 字段规格 |
|---|---|---|---|---|---|
| TBL-01 | `edu_student` | 学员/线索 | 是 | 1 万/租户 | `design/10-table-spec.md` TBL-01 |
| TBL-02 | `edu_student_guardian` | 监护人 | 是 | 2 万 | `design/10-table-spec.md` TBL-02 |
| TBL-03 | `edu_follow_up` | 跟进记录 | 是 | 20 万 | `design/10-table-spec.md` TBL-03 |
| TBL-04 | `edu_trial` | 试听 | 是 | 5 万 | `design/10-table-spec.md` TBL-04 |
| TBL-05 | `edu_teacher` | 老师 | 是 | 200 | `design/10-table-spec.md` TBL-05 |
| TBL-06 | `edu_course` | 课程 | 是 | 100 | `design/10-table-spec.md` TBL-06 |
| TBL-07 | `edu_class` | 班级 | 是 | 2000 | `design/10-table-spec.md` TBL-07 |
| TBL-08 | `edu_class_student` | 班级学员 | 是 | 20 万 | `design/10-table-spec.md` TBL-08 |
| TBL-09 | `edu_lesson` | 课次 | 是 | 20 万 | `design/10-table-spec.md` TBL-09 |
| TBL-10 | `edu_attendance` | 点名 | 是 | 500 万 | `design/10-table-spec.md` TBL-10 |
| TBL-11 | `edu_student_course` | 课时账户 | 是 | 5 万 | `design/10-table-spec.md` TBL-11 |
| TBL-12 | `edu_lesson_consume` | 课消流水 | 是 | 500 万 | `design/10-table-spec.md` TBL-12 |
| TBL-13 | `edu_order` | 订单 | 是 | 20 万 | `design/10-table-spec.md` TBL-13 |
| TBL-14 | `edu_order_item` | 订单明细 | 是 | 50 万 | `design/10-table-spec.md` TBL-14 |
| TBL-15 | `edu_payment` | 收款 | 是 | 30 万 | `design/10-table-spec.md` TBL-15 |
| TBL-16 | `edu_refund` | 退费 | 是 | 2 万 | `design/10-table-spec.md` TBL-16 |
| TBL-17 | `edu_reconcile_batch` | 对账批次 | 是 | 2000 | `design/10-table-spec.md` TBL-17 |
| TBL-18 | `edu_reconcile_snapshot` | 对账快照 | 是 | 50 万 | `design/10-table-spec.md` TBL-18 |
| TBL-19 | `edu_tenant_config` | 教育配置 | 是 | 20 | `design/10-table-spec.md` TBL-19 |
| TBL-20 | `edu_import_log` | 导入日志 | 是 | 1 万 | `design/10-table-spec.md` TBL-20 |
| TBL-21 | `edu_dict_type` | 教育字典类型（租户级，替代全局 `system_dict_type`） | 是 | 10 | `design/10-table-spec.md` TBL-21 |
| TBL-22 | `edu_dict_data` | 教育字典数据（租户级，替代全局 `system_dict_data`） | 是 | 100 | `design/10-table-spec.md` TBL-22 |

**全部 22 张表都带 `tenant_id`，全部 DO 继承 `TenantBaseDO`。** 没有全局表，也没有校区字段（一校区 = 一租户）。逐字段规格（字段名/类型/可空/默认值/索引）见 `design/10-table-spec.md`。

> 整改说明（审查意见第 9 条）：原设计把教育字典写在全局 `system_dict_*`，A 校新增的字典项会出现在 B 校下拉。现改为租户表 `edu_dict_type` / `edu_dict_data`，见 D-12。

## 3. 索引策略

统一原则：

- 唯一索引一律 `(tenant_id, 业务键)`，因为租户内唯一，跨租户可重复。
- 逻辑删除用 `deleted`，唯一索引**不含** `deleted`（与 yudao 既有表一致）；因此「删除后再建同名」会冲突 —— 处理方式：能复活的场景用复活更新（班级学员、监护人），不能复活的场景在业务层给出明确提示。
- 高频列表查询按「租户 + 状态 + 时间」建组合索引。
- 不在 `varchar(500)` 以上的字段建索引。

| 表 | 索引 | 用途 |
|---|---|---|
| `edu_student` | `uk_tenant_student_no(tenant_id, student_no)` | 编号唯一 |
| | `idx_tenant_mobile(tenant_id, mobile)` | 手机号查重/搜索 |
| | `idx_tenant_status_track(tenant_id, status, track_user_id)` | 列表与分配 |
| | `idx_tenant_next_track(tenant_id, next_track_time)` | 待办 |
| `edu_student_guardian` | `idx_tenant_student(tenant_id, student_id)` | 主档详情 |
| `edu_follow_up` | `idx_tenant_student_time(tenant_id, student_id, create_time)` | 时间轴 |
| | `idx_tenant_status_plan(tenant_id, status, planned_time)` | 逾期待办 |
| `edu_trial` | `idx_tenant_student(tenant_id, student_id)`, `idx_tenant_date(tenant_id, trial_date)` | 列表 |
| `edu_course` | `uk_tenant_code(tenant_id, code)`, `idx_tenant_status(tenant_id, status)` | 唯一 + 下拉 |
| `edu_class` | `idx_tenant_course(tenant_id, course_id)`, `idx_tenant_status(tenant_id, status)` | 列表 |
| `edu_class_student` | `uk_tenant_class_student(tenant_id, class_id, student_id)`, `idx_tenant_student(tenant_id, student_id)` | 防重 + 反查 |
| `edu_lesson` | `idx_tenant_class_date(tenant_id, class_id, lesson_date)`, `idx_tenant_teacher_date(tenant_id, teacher_id, lesson_date)` | 课表 + 冲突检测 |
| `edu_attendance` | `uk_tenant_lesson_student(tenant_id, lesson_id, student_id)`, `idx_tenant_student_date(tenant_id, student_id, lesson_id)` | 防重 + 学员课表 |
| `edu_student_course` | `idx_tenant_student(tenant_id, student_id)`, `idx_tenant_valid_to(tenant_id, valid_to, status)`, `idx_tenant_remaining(tenant_id, remaining_lessons)` | 详情 + 过期任务 + 欠课时清单（`FR-01`） |
| `edu_lesson_consume` | `uk_tenant_active_attendance_type(tenant_id, active_attendance_id, type)`, `idx_tenant_account_time(tenant_id, student_course_id, occurred_time)`, `idx_tenant_student_time(tenant_id, student_id, occurred_time)` | **防重复扣课（仅对 `status=1` 的有效行生效）** + 流水查询 |
| `edu_order` | `uk_tenant_order_no(tenant_id, order_no)`, `idx_tenant_student(tenant_id, student_id)`, `idx_tenant_status_time(tenant_id, status, deal_time)` | 列表 |
| `edu_order_item` | `idx_tenant_order(tenant_id, order_id)` | 明细 |
| `edu_payment` | `uk_tenant_payment_no(tenant_id, payment_no)`, `idx_tenant_order(tenant_id, order_id)`, `idx_tenant_paid_time(tenant_id, paid_time)` | 收款列表 |
| `edu_refund` | `uk_tenant_refund_no(tenant_id, refund_no)`, `idx_tenant_order(tenant_id, order_id)` | 退费列表 |
| `edu_reconcile_batch` | `uk_tenant_period(tenant_id, period)` | 月度唯一 |
| `edu_reconcile_snapshot` | `uk_tenant_period_account(tenant_id, period, student_course_id)` | 快照幂等 |
| `edu_tenant_config` | `uk_tenant_key(tenant_id, config_key)` | 配置读取 |
| `edu_dict_type` | `uk_tenant_type(tenant_id, type)` | 租户内字典类型唯一 |
| `edu_dict_data` | `uk_tenant_type_value(tenant_id, dict_type, value)`, `idx_tenant_type(tenant_id, dict_type)` | 租户内字典项唯一 + 按类型取 |

关键设计点（**审查整改第 4 条**）：`edu_lesson_consume` 不能直接对 `(tenant_id, attendance_id, type)` 建唯一索引——那样「请假改出勤需要补扣」时插不进第二条 `type=1`，只能去改历史流水，违背「流水只追加」原则。

改用**生成列 + 部分唯一**：

```sql
`active_attendance_id` bigint GENERATED ALWAYS AS (if(`status` = 1, `attendance_id`, NULL)) STORED,
UNIQUE KEY `uk_tenant_active_attendance_type` (`tenant_id`, `active_attendance_id`, `type`)
```

- 只有 `status=1 有效` 的行参与唯一约束；一旦撤销（`status=2`），该行的键变成 NULL，而 MySQL 唯一索引允许多个 NULL → 可以合法追加新的 `type=1` 补扣流水。
- 非点名来源（购买/调整/退费/过期）的 `attendance_id` 为 NULL，天然不受限。
- 结论：**同一 `attendance_id` 在任一时刻最多只有一条有效的同类型流水**——既不阻碍冲正，也杜绝重复扣课。

## 4. 迁移脚本

- 位置：`sql/mysql/edu/`
  - `V1__edu_schema.sql` — 22 张表
  - `V2__edu_menu_seed.sql` — 菜单与权限点
  - `V3__edu_dict_seed.sql` — 8 个字典类型与 54 条字典项（租户模板）
  - `V4__edu_config_seed.sql` — 默认配置（可选，按租户初始化）
- 无 Flyway/Liquibase，手工执行；每个脚本必须**可重复执行**：
  - 建表用 `CREATE TABLE IF NOT EXISTS`
  - 索引用「先查 `information_schema.statistics` 再建」或直接内联在建表语句里（推荐，避免二次执行报错）
  - 种子数据用 `INSERT ... ON DUPLICATE KEY UPDATE` 或 `INSERT IGNORE` + 唯一键
- 升级脚本命名 `V{n}__{desc}.sql`，只增不改；已发布的脚本永不修改。
- 回滚：每张表提供 `DROP TABLE IF EXISTS` 的 `down` 注释块（仅供开发环境使用）。

## 5. 多租户落地检查清单

- [ ] 每张表有 `tenant_id bigint NOT NULL DEFAULT 0`
- [ ] 每个 DO `extends TenantBaseDO`
- [ ] 每条唯一索引以 `tenant_id` 开头
- [ ] 每个 Mapper 查询不手写 `tenant_id` 条件（交给拦截器），除非用 `@TenantIgnore` 且有注释说明
- [ ] 定时任务必须显式遍历租户（Quartz 无线程租户上下文），使用 `TenantUtils.execute(tenantId, ...)`
- [ ] 缓存键带 `tenantId`
- [ ] 导出任务按当前租户过滤

## 6. 数据量与容量测算

单租户 1 万学员、2000 班级、20 万课次、500 万点名时：

- `edu_attendance` 约 500 万行 × ~200B ≈ 1GB
- `edu_lesson_consume` 约 500 万行 × ~250B ≈ 1.2GB
- 其余表合计 < 1GB
- 单租户年增约 1.5GB（点名 + 流水为主）

50 个租户同库 ≈ 75GB/年。超过 10 个租户或单表破千万时，触发 D-02 的「分库」评估；当前设计已把大表（点名、流水）设计为只追加 + 时间索引，便于按 `occurred_time` 归档。
