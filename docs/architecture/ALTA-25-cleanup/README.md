# ALTA-25 解耦缺陷清理 · 架构设计

| 项 | 内容 |
|---|---|
| 票号 | ALTA-25 |
| 分支 | `docs/alta-25-design`（自 `master-jdk25`） |
| 设计对象 | `docs/modules/*/sql/ddl.sql`（32 张表 / 24 条唯一键）、各模块 `design.md` / `prd.md`、`docs/modules/cross/*` |
| 输入 | PRD `docs/requirements/ALTA-25-cleanup/README.md`（PR #9，commit `ee2860a820`，2026-12-08 文档验收二审修订版，文件头状态「待 Jonny 签字」）；Jonny 2026-12-08 文档验收裁决（三处定稿 + 必修 2 项）；立项卡 v2；`docs/modules/cross/07-decisions.md` `D-01`–`D-52` |
| 本设计改动 | 仅新增本文件；`src/` 零改动，不建表，不执行任何 SQL |
| 编号水位 | `API-` 最大 154、`TBL-` 最大 32、`PERM-` 最大 081、`D-` 最大 52、`RISK-` 最大 21、`M` 最大 26；错误码 `1_003_006_013` 为 006 段最大 |
| 本票新增编号 | `PERM-082`–`PERM-086`、`D-53`–`D-65`、`RISK-28`–`RISK-30`、`M27`–`M29`、错误码 `1_003_006_014`；**不新增 `API-` 与 `TBL-` 编号** |

## 0. 结论与输入

### 0.1 一页结论

1. **本票不新增接口、不新增表。** 13 张表有改动（9 张改 DDL 文本、4 张只改行为口径），24 条唯一键中的 3 条去掉 `deleted`；所有「删除后重建」都走**既有接口 + 原位恢复**，不新开恢复接口（`D-54` / `D-55`）。
2. **唯一键分两类**：关联/明细行可恢复（`UPDATE ... SET deleted = b'0'` 或终态行原地重置），主数据与单号不可恢复（同键重建报错，不复活旧记录）。这条分类决定了 24 条键各自的恢复方式（`§2.12`）。
3. **配置写权限 1 拆 5**（`PERM-082`–`PERM-086`，菜单 `30259`–`30263`），28 项逐项归属，`dashboard.show-finance` 移出全部写权限；越权拒绝返回 HTTP 403，只读项拒绝返回 `CONFIG_READONLY` `1_003_012_004`（`D-60`）。
4. **`0` 与 `NULL` 的边界逐列定死**：PRD `FR-16-02` 的 10 列逐列裁决（`§1.3`，与 PRD §4.5 同序）——**2 列由 `NOT NULL DEFAULT 0` 改 `NULL`**（`edu_schedule_plan.class_id`、`edu_lesson_student.consume_course_id`），**8 列保留 `0`** 并逐列写明「哨兵语义 / 是否参与唯一键 / 为何保留」；另 2 列（`edu_lesson.class_id`、`edu_lesson_student.class_id`）本来就是 `NULL`，本票不改。Jonny 2026-12-08 文档验收裁决已把该口径定稿（`D-65`），封版 I `A1` 的落地形态由同封版 `B1` 给出，不再有解释空间（`§1.4`）。
5. **扣课时数是结果值，不是配置值**：六层优先级唯一（`§6.4`），`edu_lesson.dec_count` 与 `edu_lesson_student.dec_lessons` 都是算出来的结果，`0` 在这两列只有「未手填」一种含义。

### 0.2 本设计读取的既有事实

| 事实 | 出处 |
|---|---|
| 32 张表、24 条唯一键 | `grep -c "CREATE TABLE"` = 32、`grep -c "UNIQUE KEY"` = 24（`§3.1` / `§3.3` 为全量清单） |
| 3 条唯一键含 `deleted` | `docs/modules/11-setting/sql/ddl.sql:57` `uk_tenant_date`；`docs/modules/15-homework/sql/ddl.sql:44` `uk_tenant_homework_student`；`docs/modules/15-homework/sql/ddl.sql:61` `uk_tenant_homework_target` |
| 「无班级」两处写法 | `docs/modules/05-schedule/sql/ddl.sql:8` 已是 `NULL DEFAULT NULL`；`docs/modules/05-schedule/sql/ddl.sql:43` 仍为 `NOT NULL DEFAULT 0` |
| 4 列含「取课程」但语义不同 | `docs/modules/04-class/sql/ddl.sql:12` `deduct_lessons`、`:13` `teach_lessons`、`:14` `lesson_minutes`、`:16` `leave_deduct_mode`、`:19` `capacity_overflow`（共 5 行命中「取课程」） |
| 死列 | `docs/modules/03-course/sql/ddl.sql:12` `edu_course.total_lessons` |
| 硬编码默认 | `docs/modules/05-schedule/sql/ddl.sql:48` `edu_schedule_plan.dec_lessons DEFAULT 1.0` |
| 已有唯一键缺陷 | `docs/modules/09-account/sql/ddl.sql:96` `idx_tenant_batch_time (tenant_id, batch_id, occurred_time)` 引用表内不存在的 `batch_id` 列（`RISK-28`） |

### 0.3 与 PRD 的四处事实差异（设计按实际 DDL 执行，并在实现票回写 PRD）

| 编号 | PRD 原文 | 实际 | 设计口径 |
|---|---|---|---|
| 差异 1 | §8.1「作业的两张表唯一键含 `deleted`，而全库其余唯一键都不含」 | 含 `deleted` 的唯一键是 **3 条**，第三条是 `edu_holiday.uk_tenant_date`（`docs/modules/11-setting/sql/ddl.sql:57`） | 3 条全部按「去掉 `deleted` + 恢复原行」处理（`§3.3` / `D-54`），实现票同步修正 PRD §8.1 与 `AC-16-08` 的说明文字 |
| 差异 2 | `AC-16-04` 要求 `grep -rn "取课程" docs/modules/04-class/sql/ddl.sql` 对 5 列零命中 | 保留覆盖语义的 `deduct_lessons`（`:12`）与 `lesson_minutes`（`:14`）本来就写「0 = 取课程」，文件级 grep 必然命中 | DDL 文本统一改用两套措辞：保留覆盖语义的写「0 = **继承课程** …」，改为内置默认的写「0 = **内置默认** N」。文件内不再出现「取课程」四字，`AC-16-04` 可执行；`prd.md` / `design.md` 侧仍用「覆盖课程」，满足 `AC-16-05` 的「命中数 = 3」（`D-57`） |
| 差异 3 | 未覆盖 | `edu_lesson_consume` 的 `idx_tenant_batch_time` 引用不存在的 `batch_id` 列，按 DDL 建表直接失败 | 本票**不修**（超范围），登记 `RISK-28` 并要求实现票最小化处理（删除该索引一行）；补 `batch_id` 列属功能变更，另开票 |
| 差异 4 | `FR-16-02` 标题与 `AC-16-02` 都写「10 列」 | PRD v2 早期稿把 `edu_student_course.teacher_id`、`edu_class_student.consume_course_id` 写在 §4.5 主表之外，导致主表只有 8 列，与「10 行」自相矛盾 | **已解决**：PRD v2（commit `ee2860a820`）§4.5 把这两列并入主表 `#1` / `#5`，主表恰好 10 行，`§1.3` 与 PRD §4.5 逐行同序同结论（2 列改 `NULL`、8 列保留 `0`）。`edu_lesson.class_id`、`edu_lesson_student.class_id` 本来就是 `NULL`，不在 `FR-16-02` 的「哨兵 `0`」统计内，单列于 `§1.3.1` 供对照，不计入 10 列 |

### 0.4 增量总览

| 维度 | 本票增量 |
|---|---|
| 表 | 32 张不变；DDL 文本改动 9 张（`TBL-05` / `TBL-07` / `TBL-09` / `TBL-10` / `TBL-12` / `TBL-19` / `TBL-29` / `TBL-31` / `TBL-32`）；仅行为口径改动 4 张（`TBL-08` / `TBL-24` / `TBL-26` / `TBL-27`） |
| 唯一键 | 24 条不变数量；3 条去 `deleted`（`uk_tenant_date`、`uk_tenant_homework_student`、`uk_tenant_homework_target`） |
| 接口 | 不新增；24 个既有接口的契约变更（`§2.1`） |
| 权限点 | 新增 5 个按钮权限 `PERM-082`–`PERM-086` + 菜单行 `30259`–`30263`；`PERM-076` 降级 |
| 错误码 | 新增 3 条：`CONSUME_COURSE_REQUIRED` `1_003_006_014`、`ACCOUNT_DUPLICATE` `1_003_010_005`、`CONFIG_READONLY` `1_003_012_004` |
| 决策 | `D-53`–`D-65`（13 条） |
| 风险 | `RISK-22`–`RISK-27`（PRD）+ `RISK-28`–`RISK-30`（本设计新增 3 条） |
| 迁移注记 | `M27`–`M29`（3 条，各含三段） |

## 1. 总体口径

### 1.1 分层与改动边界

本票是**文档一致性清理**，不产生运行时代码。分层职责不变：

- `docs/modules/<模块>/sql/ddl.sql`：建表文本唯一真相（32 张表）。本票只改其中 9 张的列定义与注释文本，不改表数量、不改列类型（`edu_schedule_plan.class_id` 与 `edu_lesson_student.consume_course_id` 两列由 `NOT NULL DEFAULT 0` 改 `NULL DEFAULT NULL` 属可空性变更，是本票仅有的两处类型级变更）。
- `docs/modules/<模块>/design.md`：接口契约与字段说明。本票同步「8 项班级教学参数」「扣课优先级」「唯一键恢复」三处表述。
- `docs/modules/<模块>/prd.md`：业务规则与验收标准。本票同步 `FR-04-09` 一处，并修正 §8.1 唯一键数量、`AC-16-04` 措辞口径。
- `docs/modules/cross/*`：`02-permissions.md`（+5 权限点）、`03-menu.md`（+5 菜单行）、`04-errors.md`（+3 错误码）、`05-nfr.md`（承接既有 10 条指标）、`07-decisions.md`（+12 决策）、`08-risks.md`（+3 风险）、`sql/V1__edu_menu_seed.sql`（+5 行）。
- `docs/requirements/ALTA-25-cleanup/README.md`：PRD 正文（目录内只有这一个文件，无 `prd.md`）；文件头状态「待 Jonny 签字」（2026-12-08 文档验收二审修订版，`README.md:4`）。本票只按 `§0.3` 修正事实性表述、按 `§1.4` 说明与封版 `A1` 的口径关系，不改业务口径。

### 1.2 多租户与校区（一校区 = 一个租户）

#### 1.2.1 落库口径

- **一个校区 = 一个租户**（`D-02` 不变）。库内**没有** `campus` 表、**没有** `campus_id` 列，本票不引入。
- 32 张业务表全部含 `tenant_id bigint NOT NULL DEFAULT 0`，全部 DO 继承 `TenantBaseDO`；禁止 `extends BaseDO`、禁止 `@TenantIgnore`（`SmsCodeDO` 的反面写法不复用）。
- 本票改动的 13 张表逐表已确认 `tenant_id` 存在且非空（`§3.2` 每表「多租户与校区字段」一行）。
- 唯一键一律以 `tenant_id` 为第一列（24/24 条，`§3.3`）；普通索引同样以 `tenant_id` 为首列（`§3.4`）。

#### 1.2.2 查询过滤

- `TenantLineInnerInterceptor` 对全部业务表自动追加 `tenant_id = ?`（`TenantDatabaseInterceptor.java:36-39`），判定顺序：上下文 ignore → `ignore-tables` → 表无 DO → DO 不继承 `TenantBaseDO` → `@TenantIgnore`。
- 租户来自请求头 `tenant-id`；**出入参不出现 `tenantId`**。本票新增/变更的所有接口入参、出参均不含 `tenantId`。
- 跨租户访问统一返回「不存在」类错误码（`COURSE_NOT_EXISTS` 等），**不返回 403**、不泄露存在性（`C-04`）。
- 本票的 10 列哨兵裁决（`§1.3`）**不用于租户过滤**：`0` 与 `NULL` 都是租户内业务语义，与 `tenant_id` 无关。

#### 1.2.3 唯一键与租户

- 每条唯一键都含 `tenant_id`，跨租户同业务键不冲突。
- 恢复语义（`§2.12`）在租户内判定：`WHERE tenant_id = ? AND <业务键> = ?`，由拦截器补 `tenant_id`，业务代码不手写 `tenant_id` 条件。
- 主数据键（如 `uk_tenant_code`）跨租户可重复、租户内唯一；软删后同键重建**不恢复**，返回既有冲突错误码（`D-54`）。

#### 1.2.4 缓存、定时任务、开通与到期

| 项 | 口径 | 本票是否触碰 |
|---|---|---|
| 缓存键 | `edu:tenant:{tenantId}:<业务>:<key>` | 否（本票不新增缓存） |
| 定时任务 | `TenantUtils.execute(tenantId, ...)` 逐租户执行 | 否 |
| 开通初始化 | `API-128 POST /admin-api/edu/tenant/init` 写 5 角色 + 角色菜单授权 + 28 项配置，幂等（`D-14`） | 是：28 项配置的写入权限改由 `PERM-076`（超管专属）执行，5 个业务新权限不参与初始化 |
| 到期只读 | 到期写接口返回 `TENANT_EXPIRED_READONLY` `1_003_000_005`，宽限 7 天（`yudao.edu.tenant-expire-grace-days=7`） | 是：本票新增的 5 个配置写权限同样受该判定约束 |

#### 1.2.5 本票对租户口径的结论

- 不新增租户/校区字段，不新增校区维度表。
- 所有改动都在「租户内」语义上自洽：唯一键、恢复、过滤器、索引均以 `tenant_id` 为第一前缀。
- 跨租户隔离的验收仍走既有 `C-04`（跨租户返回「不存在」），本票不新增验收项。

### 1.3 空值与哨兵口径（`D-53`）

**总口径**：`NULL` = 「无关联」；`0` = 仅当该 `0` 是**真实业务维度**（如班课共用账户的「无指定老师」）或**未指定哨兵**（必须在落库前被解析成真实值）时保留。两种写法不得对同一语义并存。

**本表与 PRD §4.5 逐行同序、同结论**：10 行 = PRD `FR-16-02` 统计的 10 列；结论 **2 列改 `NULL`（`#2`、`#3`），8 列保留 `0`**（Jonny 2026-12-08 验收裁决定稿，`D-65`）。每行「理由」列同时承担封版 I `B1` 要求的三点：哨兵语义、`0` 在唯一性判定中的作用（见「唯一键影响」列）、为何保留。

| # | 列 | 文件:行 | 现值 | 裁决 | 理由（含 `B1` 三点） | 唯一键影响 |
|---|---|---|---|---|---|---|
| 1 | `edu_class_student.consume_course_id` | `docs/modules/04-class/sql/ddl.sql:36` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 未指定默认消费课程（哨兵）；入班时可能还没选课，落库前允许为空语义；点名时按「课次学员 `consume_course_id` → 本列 → 课次 `course_id`」三级解析成真实课程（`§2.6.1`） | 不在唯一键内（`uk_tenant_class_student` 为 `tenant_id` + `class_id` + `student_id`） |
| 2 | `edu_schedule_plan.class_id` | `docs/modules/05-schedule/sql/ddl.sql:43` | `NOT NULL DEFAULT 0` | **改 NULL** | `NULL` = 私教 / 无班计划，与 `edu_lesson.class_id`（`docs/modules/05-schedule/sql/ddl.sql:8`）口径一致；`0` 不是合法班级 id，保留 `0` 会让「无班」有两种写法 | 不在唯一键内；`idx_tenant_class (tenant_id, class_id, status)` 改可空后仍可用（`§3.4`） |
| 3 | `edu_lesson_student.consume_course_id` | `docs/modules/06-attendance/sql/ddl.sql:11` | `NOT NULL DEFAULT 0` | **改 NULL** | `NULL` = 尚未确定消费课程（真实中间态，不是「无关联」）；点名成功时必须写真实 `course_id`，写入前仍为空则拒绝点名并返回 `CONSUME_COURSE_REQUIRED` `1_003_006_014`（新增） | 不在唯一键内（`uk_tenant_lesson_student` 为 `tenant_id` + `lesson_id` + `student_id`），改 `NULL` 不引发重复放行 |
| 4 | `edu_lesson_student.consume_teacher_id` | `docs/modules/06-attendance/sql/ddl.sql:12` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 班课共用账户，是真实业务维度（`D-16`：班课按班级共用账户扣课，私教按老师各自建账），不是「无关联」 | 不在唯一键内 |
| 5 | `edu_student_course.teacher_id` | `docs/modules/09-account/sql/ddl.sql:10` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 班课共用账户（`D-16`）；该列进唯一键，`0` 参与唯一性判定，改 `NULL` 会让同键多行 `NULL` 不冲突（`RISK-27` 落地） | 在 `uk_tenant_student_course_teacher`（`tenant_id` + `student_id` + `course_id` + `teacher_id`）内 |
| 6 | `edu_reservation.target_id` | `docs/modules/14-reservation/sql/ddl.sql:9` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 未指定约课目标（哨兵），落库前必须是真实目标；该列进唯一键，`0` 参与唯一性判定，改 `NULL` 后同一学员对同一目标可插多行重复约课 | 在 `uk_tenant_biz_target_student`（`tenant_id` + `biz_type` + `target_id` + `student_id`）内 |
| 7 | `edu_reservation.course_id` | `docs/modules/14-reservation/sql/ddl.sql:11` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 未确定课程（哨兵）：班级约课取该班课程，私教取所购课程，成课前允许未定 | 不在唯一键内 |
| 8 | `edu_reservation.teacher_id` | `docs/modules/14-reservation/sql/ddl.sql:12` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 班级约课，上课老师取课次老师（哨兵），与「无老师」不同 | 不在唯一键内 |
| 9 | `edu_reservation.lesson_id` | `docs/modules/14-reservation/sql/ddl.sql:18` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 尚未成课（哨兵），成课后回填课次 id | 不在唯一键内 |
| 10 | `edu_reservation.operator_id` | `docs/modules/14-reservation/sql/ddl.sql:21` | `NOT NULL DEFAULT 0` | **保留 0** | `0` = 系统自动生成（哨兵，非人工操作），定时任务生成的约课没有操作人 | 不在唯一键内 |

**合计：2 列改 `NULL`（`#2`、`#3`），8 列保留 `0`。**

#### 1.3.1 已为 `NULL`、不在「哨兵 `0`」统计内的两列（对照，不计入 10 列）

这两列现状已是 `NULL DEFAULT NULL`，本票不改，也不属于 `FR-16-02` 的「哨兵 `0`」范围；列出只为让「全库『无班级』只有一种写法」这条结论可核对。

| 列 | 文件:行 | 现值 | 本票处理 | 语义 |
|---|---|---|---|---|
| `edu_lesson.class_id` | `docs/modules/05-schedule/sql/ddl.sql:8` | `NULL DEFAULT NULL` | **不改** | `NULL` = 私教课或临时课 |
| `edu_lesson_student.class_id` | `docs/modules/06-attendance/sql/ddl.sql:9` | `NULL DEFAULT NULL` | **不改** | `NULL` = 补课 / 调课生 |

**两列「0 是实值、不是继承」的澄清（`D-57`）**：`edu_class.leave_deduct_mode`（`docs/modules/04-class/sql/ddl.sql:16`）的 `0` 表示「请假不扣课」，`edu_class.absent_deduct`（`:17`）的 `0` 表示「未到不扣课」——这两列的 `0` 从来不是「取课程」，原注释里的「免扣比例取课程」是悬空引用（课程上无此列），改法见 `§3.2` TBL-07。

### 1.4 与封版 I `A1` 的口径关系（`D-65`，2026-12-08 已定稿）

封版 I 的 `A1` 裁决句写「10 处哨兵值改为 `NULL`」，同一份封版的 `B1` 又写「保留 `0` 时……写明三点」。两条并存时以哪条为准，曾是本设计上一版的未决项；**Jonny 在 2026-12-08 文档验收裁决中已定稿：按 `B1` 逐列落笔，2 列改 `NULL`、8 列保留 `0`**（PRD v2 §0 定稿表、§4.5 末段、§11.6）。本节记录依据链，不再作为待确认项。

#### 1.4.1 依据链

| 序号 | 来源 | 原文要点 | 对 `0` 的处理 |
|---|---|---|---|
| 1 | 封版 I `A1`（2026-12-07「裁决封版」评论） | 「10 处哨兵值改为 `NULL`，唯一键不再兼职做『非空/去重』检查」 | 10 列全改 `NULL` |
| 2 | 封版 I `B1`（同一条评论） | 「保留 `0` 时**不要求**声称 `0` 是合法业务主键，而要求写明三点」 | 允许保留 `0`，需写明哨兵语义、`0` 在唯一性判定中的作用、保留理由 |
| 3 | PRD v2 `FR-16-02`（`docs/requirements/ALTA-25-cleanup/README.md`） | 「对 10 列逐列给出『改 `NULL`』或『保留 `0` 并写明 `0` 的语义』；裁决写入 `D-65`，逐列表见 §4.5」 | 逐列裁决 |
| 4 | PRD v2 §4.5 十列逐列裁决表 | 逐列给出「保留 `0`」或「改 `NULL`」 | **2 列改 `NULL`（`#2`、`#3`），8 列保留 `0`** |
| 5 | Jonny 2026-12-08 文档验收裁决（PRD v2 §0 定稿表、§11.6） | 「哨兵 `0` 逐列口径：只 2 列改 `NULL`……其余 8 列保留 `0` 并逐列写明语义；`D-65` 按此定稿」「本票无新增待确认项」 | 定稿，不再讨论 |

**结论（`D-65`）**：全库 10 列中，`edu_schedule_plan.class_id`、`edu_lesson_student.consume_course_id` 两列由 `NOT NULL DEFAULT 0` 改 `NULL DEFAULT NULL`；其余 8 列保留 `0`，并在 `§1.3` 逐列写明哨兵语义、是否参与唯一键、为何保留（即 `B1` 三点）。`A1` 的落地形态由同封版的 `B1` 给出，PRD v2 按 `B1` 逐列落笔并经 Jonny 签字定稿，**本设计照此交付，无待确认项**。

#### 1.4.2 未采用 `A1` 字面口径（10 列全改 `NULL`）的理由

| 项 | 内容 |
|---|---|
| 唯一键等价性 | `uk_tenant_biz_target_student`（含 `target_id`）与 `uk_tenant_student_course_teacher`（含 `teacher_id`）两条键：`NULL` 不参与唯一性判定，同键可插多行，必须补业务层唯一校验接口与错误码（`RISK-27` 由「不落地」变为「已落地」） |
| 语义损失 | `edu_lesson_student.consume_teacher_id`、`edu_student_course.teacher_id` 的 `0` = 班课共用账户是**真实业务维度**（`D-16`），改 `NULL` 会让「班课共用账户」与「无账户」混为一谈 |
| 迁移成本 | 现存 `0` 需批量置 `NULL`，且 `target_id` / `teacher_id` 两列改 `NULL` 后要重算唯一性，`M27`–`M29` 的存量数据段与 `AC-16-02` 对照表需整体重写 |
| 裁决依据 | Jonny 2026-12-08 裁决已明确「只 2 列改 `NULL`」，`A1` 字面口径**未被执行**，本设计按裁决交付 |

## 2. 接口契约

**本票不新增 `API-` 编号。** 下表是本票改变契约的既有接口；路径与方法**一律不变**，变的是校验、入参可空性、出参与错误码集合。

### 2.1 受影响接口总览

| API | 方法 | 路径 | 入参 | 出参 | 错误码 | 权限点 | 本票变更 |
|---|---|---|---|---|---|---|---|
| `API-037` | POST | `/admin-api/edu/course/create` | `EduCourseSaveReqVO`（去掉 `totalLessons`） | `Long` | `EDU_PARAM_ERROR` `1_003_000_000`；`COURSE_CODE_DUPLICATE` `1_003_004_001` | `edu:course:create`（`PERM-036`） | 入参删 `totalLessons`；软删同 `code` 重建返回 `COURSE_CODE_DUPLICATE`，不恢复旧课程 |
| `API-038` | PUT | `/admin-api/edu/course/update` | `EduCourseSaveReqVO`（去掉 `totalLessons`） | `Boolean` | `COURSE_NOT_EXISTS` `1_003_004_000`；`COURSE_CODE_DUPLICATE` `1_003_004_001` | `edu:course:update`（`PERM-041`） | 同上 |
| `API-048` | POST | `/admin-api/edu/class/create` | `EduClassSaveReqVO`（`courseIds` 1–50） | `Long` | `CLASS_COURSE_DUPLICATE` `1_003_005_005`；`COURSE_NOT_EXISTS` `1_003_004_000` | `edu:class:create`（`PERM-042`） | 课程集合写入改为「存在即复用、软删即恢复、不存在才插入」；`courseIds` 内部去重后仍重复 → `EDU_PARAM_ERROR` |
| `API-049` | PUT | `/admin-api/edu/class/update` | `EduClassSaveReqVO`（全量覆盖 `courseIds`） | `Boolean` | `CLASS_NOT_EXISTS` `1_003_005_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006` | `edu:class:update`（`PERM-044`） | 全量覆盖改差量对齐：交集不动、缺失插入、软删行原地复活、多余置 `deleted = b'1'`；不再物理删除（`§2.5`） |
| `API-055` | POST | `/admin-api/edu/class/add-student` | `EduClassStudentReqVO`（`classId` / `studentId` / `reason` / `consumeCourseId` / `joinDate`） | `Long` | `CLASS_STUDENT_DUPLICATE` `1_003_005_001`；`CLASS_FULL` `1_003_005_002`；`CLASS_COURSE_NOT_ENROLLED` `1_003_005_007` | `edu:class:update`（`PERM-044`） | 软删行或终态行存在时**恢复原行**并刷新 `reason` / `join_date` / `consume_course_id`，不新增行（`§2.6`） |
| `API-056` | PUT | `/admin-api/edu/class/remove-student` | `EduClassStudentReqVO`（`classId` / `studentId` / `reason`） | `Boolean` | `CLASS_STUDENT_NOT_EXISTS` `1_003_005_003`；`CLASS_STATUS_INVALID` `1_003_005_004` | `edu:class:update`（`PERM-044`） | 移出 / 退班写 `status = 3`（退班）或 `2`（转出）并写 `quit_date`，**行不删除**；同一学员可再次入班（复用该行） |
| `API-057` | POST | `/admin-api/edu/class/add-students` | `EduClassStudentBatchReqVO`（`classId` + `studentIds` 1–100） | `EduClassStudentBatchRespVO`（`successCount` / `skipCount` / `failList`） | `CLASS_NOT_EXISTS` `1_003_005_000`；`EDU_PARAM_ERROR` `1_003_000_000` | `edu:class:update`（`PERM-044`） | 逐条按 `API-055` 口径恢复或新增；`skipCount` 统计「已在读」的重复项，不报错 |
| `API-079` | POST | `/admin-api/edu/class/transfer-student` | `EduClassStudentTransferReqVO`（`sourceClassId` / `studentId` / `targetClassId`） | `Boolean` | `CLASS_STUDENT_NOT_EXISTS` `1_003_005_003`；`CLASS_STUDENT_DUPLICATE` `1_003_005_001` | `edu:class:update`（`PERM-044`） | 目标班已有该学员的**终态行**时恢复该行；已有在读行 → `CLASS_STUDENT_DUPLICATE` |
| `API-060` | POST | `/admin-api/edu/lesson/create` | `EduLessonSaveReqVO`（含 `confirmConflict`） | `EduLessonSaveRespVO` | `EDU_PARAM_ERROR` `1_003_000_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006`；`COURSE_NOT_EXISTS` `1_003_004_000` | `edu:lesson:create`（`PERM-045`） | `classId` 可为空；非空时 `courseId` 必须在班级课程集合内；`decCount` 由服务端按 `§6.4` 计算，入参不接收 |
| `API-061` | PUT | `/admin-api/edu/lesson/update` | `EduLessonSaveReqVO`（含 `confirmConflict`） | `EduLessonSaveRespVO` | `LESSON_NOT_EXISTS` `1_003_006_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006`；`LESSON_HAS_ATTENDANCE` `1_003_006_003`；`LESSON_STATUS_INVALID` `1_003_006_004`；`LESSON_CONFLICT_UNCONFIRMED` `1_003_006_013` | `edu:lesson:update`（`PERM-047`） | 改课（`courseId` 变更）按 `§2.4` 三事件规则强校验新值、不回写历史；改课后重算 `decCount` |
| `API-066` | POST | `/admin-api/edu/lesson/batch-create` | `EduLessonBatchCreateReqVO` | `EduLessonBatchCreateRespVO` | `LESSON_NOT_EXISTS` `1_003_006_000`；`EDU_PARAM_ERROR` `1_003_000_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006` | `edu:lesson:create`（`PERM-045`） | 同 `API-060`；`classId` 为空的行跳过班级课程校验 |
| `API-073` | POST | `/admin-api/edu/schedule-plan/create` | `EduSchedulePlanSaveReqVO`（`classId` 可空） | `Long` | `CLASS_NOT_EXISTS` `1_003_005_000`；`COURSE_NOT_EXISTS` `1_003_004_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006`；`EDU_PARAM_ERROR` `1_003_000_000` | `edu:schedule:create`（`PERM-055`） | `classId` 可空（空 = 无班计划）；非空时 `courseId` 必须在班级课程集合内；`decLessons` 允许 `0.0` |
| `API-074` | PUT | `/admin-api/edu/schedule-plan/update` | `EduSchedulePlanSaveReqVO` | `Boolean` | `SCHEDULE_PLAN_NOT_EXISTS` `1_003_006_010`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006` | `edu:schedule:update`（`PERM-057`） | 同 `API-073`；`classId` 由非空改空时，已生成课次不回写 |
| `API-078` | POST | `/admin-api/edu/schedule-plan/generate?id=` | `id: Long` | `EduScheduleGenerateRespVO` | `SCHEDULE_PLAN_EMPTY_RULE` `1_003_006_012`；`SCHEDULE_PLAN_STATUS_INVALID` `1_003_006_011`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006` | `edu:schedule:update`（`PERM-057`） | 生成课次时 `decCount` 按 `§6.4` 的 L3–L6 计算；`classId` 为空写 `NULL` |
| `API-080` | POST | `/admin-api/edu/lesson-student/check` | `EduLessonStudentCheckReqVO` | `EduLessonStudentCheckRespVO` | `ATTENDANCE_NOT_EXISTS` `1_003_007_000`；`EDU_PARAM_ERROR` `1_003_000_000`；`ACCOUNT_INSUFFICIENT` `1_003_010_001`；`CONSUME_COURSE_REQUIRED` `1_003_006_014`（新增） | `edu:attendance:check`（`PERM-048`） | 实扣按 `§6.4` 的 L1/L2 取值写 `dec_lessons`；扣课写 `active_lesson_student_id = lesson_student_id`；**点名成功必须写真实 `consume_course_id`**（`§2.6.1`） |
| `API-081` | POST | `/admin-api/edu/lesson-student/batch-check` | `EduLessonStudentBatchCheckReqVO`（≤30 条） | `EduLessonStudentBatchCheckRespVO` | `ATTENDANCE_NOT_EXISTS` `1_003_007_000`；`EDU_PARAM_ERROR` `1_003_000_000`；`ACCOUNT_INSUFFICIENT` `1_003_010_001`；`CONSUME_COURSE_REQUIRED` `1_003_006_014`（新增） | `edu:attendance:check`（`PERM-048`） | 同 `API-080`；任一条 `CONSUME_COURSE_REQUIRED` → 整批拒绝（同事务），返回失败条目明细 |
| `API-083` | PUT | `/admin-api/edu/lesson-student/revoke` | `EduLessonStudentRevokeReqVO` | `Boolean` | `ATTENDANCE_NOT_EXISTS` `1_003_007_000`；`ATTENDANCE_REVOKE_EXPIRED` `1_003_007_001` | `edu:attendance:revoke`（`PERM-049`） | 撤销时把原扣课流水 `status` 置 2 **且** `active_lesson_student_id` 置 `NULL`（释放部分唯一键，`§5.2`） |
| `API-100` | POST | `/admin-api/edu/payment/create` | `EduPaymentSaveReqVO` | `Long` | `EDU_PARAM_ERROR` `1_003_000_000`；`ACCOUNT_DUPLICATE` `1_003_010_005`（新增） | `edu:payment:create`（`PERM-064`） | `order.auto-create-account = true` 时开户改「存在即复用、软删即恢复、在读即禁止」；冲突返回 `ACCOUNT_DUPLICATE`（`§2.7`） |
| `API-126` | GET | `/admin-api/edu/config/list` | 无 | `List<EduConfigRespVO>`（新增 `group` / `editable`） | 无业务错误码 | `edu:config:query`（`PERM-021`） | 出参新增 `group`（5 组之一或 `readonly`）与 `editable`（按调用方持有的 5 个写权限逐项计算） |
| `API-127` | PUT | `/admin-api/edu/config/update` | `EduConfigSaveReqVO`（批量 `items[]{configKey,value}`） | `Boolean` | `CONFIG_KEY_NOT_EXISTS` `1_003_012_000`；`CONFIG_READONLY` `1_003_012_004`（新增）；`EDU_PARAM_ERROR` `1_003_000_000`；HTTP 403（无该组权限） | 5 个写权限之一 + `edu:config:query`（`PERM-082`–`PERM-086`） | 权限模型由单点改为「入口 5 选 1 + 逐项按组校验」；只读项拒绝；整批同事务（`§2.2`） |
| `API-128` | POST | `/admin-api/edu/tenant/init` | 无 | `EduTenantInitRespVO` | `EDU_PARAM_ERROR` `1_003_000_000` | `edu:config:update`（`PERM-076`，降级为超管专属） | 权限点保留但仅用于初始化写；不授予 5 个业务角色（`D-60`） |
| `API-137` | POST | `/admin-api/edu/reservation/create` | `EduReservationCreateReqVO`（`bizType` / `targetId` / `studentId` / `courseId` / `teacherId` / `remark`） | `Long` | `RESERVATION_NOT_OPEN` `1_003_014_006`；`RESERVATION_FULL` `1_003_014_002`；`RESERVATION_DUPLICATE` `1_003_014_003`；`TEACHER_AVAILABLE_NOT_EXISTS` `1_003_014_005`；`EDU_PARAM_ERROR` `1_003_000_000` | `edu:reservation:update`（`PERM-051`） | 同键已有**取消终态行**时复用该行（重置 `status = 0`、刷新 `reserve_date` / `start_time` / `end_time`、清 `cancel_time` / `approve_time`），不插入新行（`§2.8`） |
| `API-139` | PUT | `/admin-api/edu/reservation/cancel?id=` | `id: Long` | `Boolean` | `RESERVATION_NOT_EXISTS` `1_003_014_004`；`RESERVATION_STATUS_INVALID` `1_003_014_001` | `edu:reservation:update`（`PERM-051`） | 取消把 `status` 置 2 并写 `cancel_time`，行保留、键仍占用；取消后同一目标可再约（走 `API-137` 复用） |
| `API-144` | POST | `/admin-api/edu/holiday/save` | `EduHolidaySaveReqVO`（`id` 可空） | `Long` | `HOLIDAY_DATE_DUPLICATE` `1_003_012_003`；`EDU_PARAM_ERROR` `1_003_000_000` | `edu:holiday:update`（`PERM-078`） | 同租户同日期已有软删行时恢复该行并覆盖 `name` / `type`；活跃行存在 → `HOLIDAY_DATE_DUPLICATE`（`§2.9`） |
| `API-145` | DELETE | `/admin-api/edu/holiday/delete?id=` | `id: Long` | `Boolean` | 无业务错误码（不存在时幂等返回 `true`） | `edu:holiday:update`（`PERM-078`） | 逻辑删除；删除后同一日期可再登记（恢复） |
| `API-149` | POST | `/admin-api/edu/homework/create` | `EduHomeworkSaveReqVO`（`targets` 1–20） | `Long` | `CLASS_NOT_EXISTS` `1_003_005_000`；`STUDENT_NOT_EXISTS` `1_003_001_000`；`LESSON_NOT_EXISTS` `1_003_006_000`；`EDU_PARAM_ERROR` `1_003_000_000` | `edu:homework:publish`（`PERM-080`） | `targets` 内同一 `(targetType,targetId)` 去重后仍重复 → `EDU_PARAM_ERROR`；与既有布置行冲突见 `API-150` |
| `API-150` | PUT | `/admin-api/edu/homework/update` | `EduHomeworkSaveReqVO`（`id` 必填） | `Boolean` | `HOMEWORK_NOT_EXISTS` `1_003_015_000`；`HOMEWORK_STATUS_INVALID` `1_003_015_001`；`CLASS_NOT_EXISTS` `1_003_005_000`；`STUDENT_NOT_EXISTS` `1_003_001_000`；`LESSON_NOT_EXISTS` `1_003_006_000`；`EDU_IDEMPOTENT_REPEAT` `1_003_000_002`；`EDU_PARAM_ERROR` `1_003_000_000` | `edu:homework:publish`（`PERM-080`） | `targets` 差量对齐不变；唯一键去掉 `deleted` 后，复活规则改为「同键只有一行，复活即置 `deleted = b'0'`」（`§2.10`） |
| `API-151` | PUT | `/admin-api/edu/homework/status` | `EduHomeworkStatusReqVO`（`id` / `status`） | `Boolean` | `HOMEWORK_NOT_EXISTS` `1_003_015_000`；`HOMEWORK_STATUS_INVALID` `1_003_015_001`；`EDU_IDEMPOTENT_REPEAT` `1_003_000_002`；`EDU_PARAM_ERROR` `1_003_000_000` | `edu:homework:publish`（`PERM-080`） | 发布时补齐 `edu_homework_record` 按「不存在才插入」执行，同键唯一键兜底；重复发布命中 `EDU_IDEMPOTENT_REPEAT` |

### 2.2 `API-127` 配置保存（权限模型改写）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `PUT /admin-api/edu/config/update` |
| 入参 | `EduConfigSaveReqVO`：`items` 必填 1–28 项，元素 `{ configKey: String(≤100), value: String(≤500) }`；`configKey` 同一请求内不得重复 |
| 出参 | `Boolean`（全部写入成功返回 `true`；任一项失败整批不写） |
| 错误码 | `CONFIG_KEY_NOT_EXISTS` `1_003_012_000`（键不在 28 项注册表）；`CONFIG_READONLY` `1_003_012_004`（键为只读项 `dashboard.show-finance`）；`EDU_PARAM_ERROR` `1_003_000_000`（值域 / 必填 / 重复键）；HTTP 403（调用方不持有该项所属组的写权限）；`TENANT_EXPIRED_READONLY` `1_003_000_005`（租户到期） |
| 权限点 | 入口：`@PreAuthorize("@ss.hasAnyPermission('edu:config:query','edu:config:account:update','edu:config:sales:update','edu:config:schedule:update','edu:config:order:update','edu:config:reservation:update')")`；逐项：按 `configKey` 所属组要求对应写权限 |

**校验顺序（固定，不允许调换）**：

1. 租户到期判定 → `TENANT_EXPIRED_READONLY`。
2. 结构校验（`items` 非空、`configKey` 不重复、键在注册表内）→ `EDU_PARAM_ERROR` / `CONFIG_KEY_NOT_EXISTS`。
3. **权限校验（逐项）**：任一项所属组无写权限 → HTTP 403，整批拒绝；`dashboard.show-finance` 无论持有什么写权限 → `CONFIG_READONLY`。
4. 值域校验（按 `§6.2` 的取值范围）→ `EDU_PARAM_ERROR`。
5. 单事务写入 28 项中的本次项；任一项写失败整批回滚。

**为什么不在 `@PreAuthorize` 上按组拆接口**：拆成 5 个路径会让前端一次保存要发 5 个请求、并产生「部分成功」的中间态；单接口 + 服务内逐项校验保证「一次保存要么全成要么全败」（`D-60`）。

**不做的事**：不新增「配置项注册表」表；28 项白名单与组归属是代码常量，与 `§6.2` 逐项一一对应。

### 2.3 `API-073` / `API-074` 排课计划（`class_id` 可空）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/schedule-plan/create`、`PUT /admin-api/edu/schedule-plan/update` |
| 入参 | `EduSchedulePlanSaveReqVO`：`classId`（可空，空 = 无班计划）、`courseId`（必填）、`name`（1–100）、`startDate` / `endDate`（`endDate ≥ startDate`）、`decLessons`（0.0–99.9，`0.0` = 继承下一层）、`excludeHoliday`、`rules`（1–20 条，元素 `weekDay` 1–7 / `startTime` < `endTime` / `classroom` ≤50 / `teacherId` 可空）、`remark` ≤500 |
| 出参 | `Long`（新建主键）/ `Boolean` |
| 错误码 | `CLASS_NOT_EXISTS` `1_003_005_000`（`classId` 非空且不存在）；`COURSE_NOT_EXISTS` `1_003_004_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006`（`classId` 非空且 `courseId` 不在班级课程集合）；`SCHEDULE_PLAN_NOT_EXISTS` `1_003_006_010`（update）；`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:schedule:create`（`PERM-055`）/ `edu:schedule:update`（`PERM-057`） |

**语义**：`classId = NULL` 时跳过一切班级相关校验（班级存在性、班级课程集合、班级容量），`API-078` 生成课次时写 `class_id = NULL`；`classId` 非空时三处校验全做。`classId` 由非空改为 `NULL` 时，已生成课次的 `class_id` **不回写**（历史快照，`D-59`）。

### 2.4 `API-060` / `API-061` / `API-066` 课次写入

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/lesson/create`、`PUT /admin-api/edu/lesson/update`、`POST /admin-api/edu/lesson/batch-create` |
| 入参 | `EduLessonSaveReqVO`：`classId`（可空）、`courseId`（必填）、`teacherId`、`classroom`、`lessonDate`、`startTime` < `endTime`、`onTrial`、`confirmConflict`、`openReserve` / `reserveCapacity` / `maxPerStudent` / `minStudents`（D-35 / D-36 既有字段，本票不改语义）。**不接收 `decCount`** |
| 出参 | `EduLessonSaveRespVO`（`id`、`conflictFlag`、`conflictDetail`） |
| 错误码 | `EDU_PARAM_ERROR` `1_003_000_000`；`COURSE_NOT_EXISTS` `1_003_004_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006`；`LESSON_NOT_EXISTS` `1_003_006_000`（update）；`LESSON_HAS_ATTENDANCE` `1_003_006_003`；`LESSON_STATUS_INVALID` `1_003_006_004`；`LESSON_CONFLICT_UNCONFIRMED` `1_003_006_013` |
| 权限点 | `edu:lesson:create`（`PERM-045`）/ `edu:lesson:update`（`PERM-047`） |

**三条写入规则（`D-59`，对应 AC-16-15 的三个事件）**：

| 事件 | 历史数据 | 新数据 | 错误码 |
|---|---|---|---|
| ① 班级移除课程（`API-049` 把 `courseIds` 收窄） | 已存在课次的 `course_id` 保留，不回写、不删除、不置空 | 该班后续排该课程的课次一律拒绝 | `CLASS_COURSE_NOT_EXISTS` `1_003_005_006` |
| ② 课程删除（`API-039`） | 被课次、班级、订单引用的课程不可删（`COURSE_REFERENCED` `1_003_004_003` 判据含 `edu_lesson.course_id`、`edu_class_course.course_id`） | 新建课次引用已删课程 → 拒绝 | `COURSE_NOT_EXISTS` `1_003_004_000` |
| ③ 课次改课（`API-061` 改 `courseId`） | 已点名（`LESSON_HAS_ATTENDANCE`）不允许改课；未点名时改课不回写历史课消 | 新 `course_id` 必须在班级课程集合内（`classId` 为空时不做此校验）；改课后按 `§6.4` 重算 `dec_count` | `CLASS_COURSE_NOT_EXISTS` `1_003_005_006` / `LESSON_HAS_ATTENDANCE` `1_003_006_003` |

**查询口径**：`course_id` 是快照列。列表与详情按 `edu_lesson.course_id` 显示当时课程名（`JOIN edu_course` 用 `id` 匹配，课程软删时仍返回名称，不做 `deleted = 0` 过滤）——这条写死，避免实现时按 `deleted = 0` 过滤导致历史课次课程名空白。

### 2.5 `API-049` 班级课程集合（恢复 + 差量）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `PUT /admin-api/edu/class/update` |
| 入参 | `EduClassSaveReqVO`：`id` 必填；`courseIds` 必填 1–50，元素去重后仍重复 → `EDU_PARAM_ERROR`；`courses[]{courseId, decLessons, sort}` 按 `courseId` 对齐 |
| 出参 | `Boolean` |
| 错误码 | `CLASS_NOT_EXISTS` `1_003_005_000`；`COURSE_NOT_EXISTS` `1_003_004_000`；`CLASS_COURSE_NOT_EXISTS` `1_003_005_006`（`courseIds` 为空）；`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:class:update`（`PERM-044`） |

**差量对齐算法（写死）**：对 `edu_class_course` 现有行（含 `deleted = b'1'` 的行）按 `course_id` 建映射；目标集合中的每个 `courseId`：

1. 无行 → `INSERT`（`deleted = b'0'`）；
2. 有行且 `deleted = b'0'` → `UPDATE` 仅刷 `dec_lessons` / `sort`（交集不动键）；
3. 有行且 `deleted = b'1'` → `UPDATE ... SET deleted = b'0', dec_lessons = ?, sort = ?`（原地复活，不加行）。

目标集合之外的行 → `UPDATE ... SET deleted = b'1'`（逻辑删除，不物理删除）。整段在班级更新同一事务内。**不使用先 `DELETE` 再 `INSERT`**：那会撞 `uk_tenant_class_course` 且丢历史。

### 2.6 `API-055` / `API-056` / `API-057` 班级学员（恢复 + 终态复用）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/class/add-student`、`PUT /admin-api/edu/class/remove-student`、`POST /admin-api/edu/class/add-students` |
| 入参 | `EduClassStudentReqVO`：`classId`、`studentId`、`reason`（1 报名 / 2 补课 / 3 试听 / 4 转班）、`consumeCourseId`（可空，空则落 `0`）、`joinDate`（默认当天） |
| 出参 | `Long` / `Boolean` / `EduClassStudentBatchRespVO` |
| 错误码 | `CLASS_NOT_EXISTS` `1_003_005_000`；`CLASS_STUDENT_DUPLICATE` `1_003_005_001`；`CLASS_FULL` `1_003_005_002`；`CLASS_STUDENT_NOT_EXISTS` `1_003_005_003`；`CLASS_STATUS_INVALID` `1_003_005_004`；`CLASS_COURSE_NOT_ENROLLED` `1_003_005_007` |
| 权限点 | `edu:class:update`（`PERM-044`） |

**入班判定顺序**：

1. 班级存在且 `status ∈ {0 招生中, 1 开课中}`，否则 `CLASS_STATUS_INVALID`。
2. 该班该学员行：`deleted = b'0'` 且 `status = 1 在读` → `CLASS_STUDENT_DUPLICATE`。
3. 否则容量校验（`capacity_overflow = 0` 时在读人数 ≥ `capacity` → `CLASS_FULL`）。
4. 消费课程校验：`consumeCourseId` 非空且不在该班课程集合 → `CLASS_COURSE_NOT_ENROLLED`。
5. 写入：`deleted = b'1'` 的行 → `UPDATE SET deleted = b'0', status = 1, reason, join_date, quit_date = NULL, consume_course_id`；`status ∈ {2, 3}` 的终态行 → `UPDATE SET status = 1, reason, join_date, quit_date = NULL, consume_course_id`；无行 → `INSERT`。

**退班 / 转出**：`API-056` 只允许 `status = 1` 的行迁移到 `2`（转出）或 `3`（退班），写 `quit_date = 当天`；**不删除行、不置 `deleted`**，键继续占用（`D-56`）。转班由 `API-079` 在同一事务写「原班 `1 → 2`」+「目标班恢复或新增 `1`」。

#### 2.6.1 点名写 `edu_lesson_student.consume_course_id` 的取值规则（新增错误码）

`edu_lesson_student.consume_course_id` 改为 `NULL DEFAULT NULL` 后，`NULL` 是**合法中间态**（尚未确定消费课程），但**不是合法扣课态**。规则写死为「点名时解析 + 解析结果回写 + 解析不到就拒绝」，与 PRD §4.3 与 §4.5 `#1` / `#3` 同时对齐：

1. 请求显式传 `consumeCourseId`（`> 0`）→ 用它。
2. 否则读该行 `edu_lesson_student.consume_course_id`，非 `NULL` 且 `> 0` → 用它。
3. 否则读 `edu_class_student.consume_course_id`（同班同学员行），`> 0` → 用它。
4. 否则读 `edu_lesson.course_id`。

**解析结果必须 `> 0` 的真实课程 id**，否则点名拒绝并返回 `CONSUME_COURSE_REQUIRED` `1_003_006_014`：不写扣课流水、不改 `dec_lessons`。解析成功后把结果**回写** `edu_lesson_student.consume_course_id`，保证「点名成功的行一定有真实课程」（PRD §4.3「点名成功时必须写真实 `course_id`」）。

**关于第 4 步与错误码可达性（如实记录）**：`edu_lesson.course_id` 在 DDL 中是 `bigint NOT NULL`（`docs/modules/05-schedule/sql/ddl.sql:10`），因此第 4 步在**当前库结构**下总能取到值，`CONSUME_COURSE_REQUIRED` 在正常流程中不可达。该错误码仍然必须实现并登记（`AC-16-18` 要求 `docs/modules/cross/04-errors.md` 命中），作用是**防御性断言**：一旦第 4 步取到的值缺失或 `≤ 0`（例如未来 `edu_lesson.course_id` 放开可空、或数据被外部写入破坏），点名必须失败，而不是写一条没有课程归属的扣课流水。这一点不隐藏、不靠约定兜底（`RISK-23`）。

`API-081` 批量点名为整批同事务：任一条返回 `CONSUME_COURSE_REQUIRED` 则整批不写，响应体给出失败条目（`lessonStudentId` + 错误码）。

### 2.7 `API-100` 收款（账户恢复）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/payment/create` |
| 入参 | `EduPaymentSaveReqVO`：`orderId`、`amount`（> 0，两位小数）、`payMethod`、`payTime`、`clientToken`（幂等键，≤64）、`remark`。**不含账户字段**：账户由 `order.auto-create-account` 驱动自动创建 |
| 出参 | `Long`（收款编号） |
| 错误码 | `EDU_PARAM_ERROR` `1_003_000_000`；`ACCOUNT_DUPLICATE` `1_003_010_005`（同键已有 `deleted = b'0'` 的账户行且来源冲突）；`EDU_IDEMPOTENT_REPEAT` `1_003_000_002`（`clientToken` 重复）；`TENANT_EXPIRED_READONLY` `1_003_000_005` |
| 权限点 | `edu:payment:create`（`PERM-064`） |

**开户判定（`D-55`）**：按 `(student_id, course_id, teacher_id)` 查 `edu_student_course`（拦截器补 `tenant_id`）：

1. `deleted = b'0'` 且 `status ∈ {1,2,3,5}` → **复用该账户**（入账批次挂到它，不新建）；
2. `deleted = b'0'` 且 `status = 4 已退` → 复用并置 `status = 1`（退课后重购是同一账户）；
3. `deleted = b'1'` → `UPDATE ... SET deleted = b'0', status = 1` 恢复原行，保留 `total_lessons` / `consumed_lessons` 等累计值的**延续**语义（新批次另插入 `edu_account_batch`）；
4. 无行 → `INSERT`；
5. 并发两条同键请求：先到者插入/恢复成功，后到者命中唯一键 → 捕获 `DuplicateKeyException` → 重查一次并按 1–3 复用；重查仍冲突 → `ACCOUNT_DUPLICATE`。

### 2.8 `API-137` / `API-139` 约课（终态行复用）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/reservation/create`、`PUT /admin-api/edu/reservation/cancel?id=` |
| 入参 | `EduReservationCreateReqVO`：`bizType`（1 班级 / 2 私教）、`targetId`（必填，> 0）、`studentId`、`courseId`（可空，落 `0`）、`teacherId`（可空，落 `0`）、`remark` ≤200。`cancel` 只收 `id` |
| 出参 | `Long` / `Boolean` |
| 错误码 | `RESERVATION_NOT_OPEN` `1_003_014_006`；`RESERVATION_FULL` `1_003_014_002`；`RESERVATION_DUPLICATE` `1_003_014_003`；`RESERVATION_NOT_EXISTS` `1_003_014_004`；`RESERVATION_STATUS_INVALID` `1_003_014_001`；`TEACHER_AVAILABLE_NOT_EXISTS` `1_003_014_005`；`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:reservation:update`（`PERM-051`） |

**约课判定顺序（`D-56`）**：① 约课开关与课次开放（`reservation.enabled`、`open_reserve`）→ `RESERVATION_NOT_OPEN`；② 目标可约性（私教时段必须可用）→ `TEACHER_AVAILABLE_NOT_EXISTS`；③ 容量（`reservedCount < capacity`）→ `RESERVATION_FULL`；④ 同日次数上限（`reservation.max-per-student-per-day`）→ `RESERVATION_DUPLICATE`；⑤ 同键行：`status ∈ {0,1,3,4,5}` → `RESERVATION_DUPLICATE`；`status = 2 已取消` → **复用该行**：`UPDATE SET status = 0（或 5）、reserve_date、start_time、end_time、course_id、teacher_id、lesson_id = 0、cancel_time = NULL、approve_time = NULL、remark`；无行 → `INSERT`。

**取消**：`API-139` 只允许 `status ∈ {0,1,5}` → `status = 2` 且写 `cancel_time`；`status ∈ {2,3,4}` → `RESERVATION_STATUS_INVALID`。取消释放座位（`reservedCount` 只统计 `{0,1,5}`）。行保留，历史取消时间被下一次复用覆盖——审计依赖操作日志（`RISK-29`）。

### 2.9 `API-144` / `API-145` 节假日（恢复）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/holiday/save`、`DELETE /admin-api/edu/holiday/delete?id=` |
| 入参 | `EduHolidaySaveReqVO`：`id`（可空）、`holidayDate`（必填）、`name`（1–32）、`type`（1 法定 / 2 自定义） |
| 出参 | `Long` / `Boolean` |
| 错误码 | `HOLIDAY_DATE_DUPLICATE` `1_003_012_003`；`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:holiday:update`（`PERM-078`） |

**同键处理**：`uk_tenant_date (tenant_id, holiday_date)` 去掉 `deleted` 后，同一日期在表内只有一行。新增时若该日期已有 `deleted = b'1'` 行 → 原位复活并覆盖 `name` / `type`；已有 `deleted = b'0'` 行 → `HOLIDAY_DATE_DUPLICATE`。修改（带 `id`）时若把日期改成另一已存在日期 → `HOLIDAY_DATE_DUPLICATE`。删除后同一日期可再登记（`AC-16-11` 的两轮闭环）。

### 2.10 `API-149` / `API-150` / `API-151` 作业（恢复）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/homework/create`、`PUT /admin-api/edu/homework/update`、`PUT /admin-api/edu/homework/status` |
| 入参 | `EduHomeworkSaveReqVO`：`targets` 1–20（元素 `targetType` 1/2、`targetId`）、`lessonId`（可空）、`title` 1–100、`content` ≤2000、`attachUrls` ≤5、`dueTime`；`EduHomeworkStatusReqVO`：`id`、`status`（1 发布 / 0 撤回） |
| 出参 | `Long` / `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`；`HOMEWORK_STATUS_INVALID` `1_003_015_001`；`CLASS_NOT_EXISTS` `1_003_005_000`；`STUDENT_NOT_EXISTS` `1_003_001_000`；`LESSON_NOT_EXISTS` `1_003_006_000`；`EDU_IDEMPOTENT_REPEAT` `1_003_000_002`；`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |

**两条唯一键去掉 `deleted` 后的写入规则**：

- `edu_homework_target`（`homework_id`, `target_type`, `target_id`）：`targets` 差量对齐时，同键已有行（不论 `deleted`）→ `UPDATE SET deleted = b'0'`（复活）；不再允许「同键一行 `deleted = 0` + 一行 `deleted = 1`」（`RISK-21` 的成因被结构性消除）。同一作业对同一对象重复布置且活行已存在 → `EDU_IDEMPOTENT_REPEAT`。
- `edu_homework_record`（`homework_id`, `student_id`）：发布时按班级名单补齐，写法为 `INSERT ... SELECT ... WHERE NOT EXISTS (同键)`；复活用 `UPDATE SET deleted = b'0', status = 0, submit_time = NULL, score = NULL, remark = ''`。
- `API-151` 发布与撤回仍是条件更新（`WHERE id = ? AND status = expected AND deleted = 0`），并发双击只成功一次。

### 2.11 `API-037` / `API-038` 课程（`total_lessons` 删列）

| 项 | 内容 |
|---|---|
| 路径 / 方法 | `POST /admin-api/edu/course/create`、`PUT /admin-api/edu/course/update` |
| 入参 | `EduCourseSaveReqVO`：去掉 `totalLessons`；其余字段不变（`name` 1–100、`code` ≤50、`classType`、`deductMode`、`lessonMinutes` 30–300、`unitPrice` ≥0、`validDays` ≥0、`status`、`sort`、`description` ≤500、`maxStudents` 0–3、`decLessons` 0.1–99.9） |
| 出参 | `Long` / `Boolean`；`EduCourseRespVO` 同步去掉 `totalLessons` |
| 错误码 | `EDU_PARAM_ERROR` `1_003_000_000`；`COURSE_CODE_DUPLICATE` `1_003_004_001`；`COURSE_NOT_EXISTS` `1_003_004_000` |
| 权限点 | `edu:course:create`（`PERM-036`）/ `edu:course:update`（`PERM-041`） |

**软删同 `code` 重建**：`uk_tenant_code (tenant_id, code)` 不含 `deleted`，软删行继续占用该键。主数据不恢复（`D-54`）——创建返回 `COURSE_CODE_DUPLICATE`，提示用户改 `code` 或恢复原课程（恢复原课程走课程启用，不在本票范围）。前端当前无教育域页面，无消费方受影响。

### 2.12 恢复契约总表（24 条唯一键）

`API-` 列写的是**承载恢复的既有接口**，不是新接口。`edu_idem` = `EDU_IDEMPOTENT_REPEAT` `1_003_000_002`（无专用错误码时的统一兜底，`D-54`）。

| # | 唯一键 | 表 | 类别 | 允许出现的重复行 | 必须禁止的重复行 | 恢复接口 | 错误码 | 恢复方式 |
|---|---|---|---|---|---|---|---|---|
| 1 | `uk_tenant_code` | `edu_course` | 主数据 | 无（同租户同 `code` 只 1 行，含软删行） | 任意第 2 行 | `API-037` | `COURSE_CODE_DUPLICATE` `1_003_004_001` | 不恢复；改 `code` 或启用原课程 |
| 2 | `uk_tenant_course_name` | `edu_course_price` | 主数据 | 无 | 同课程同价目名第 2 行 | `API-044` | `edu_idem` | 不恢复 |
| 3 | `uk_tenant_class_student` | `edu_class_student` | 关联行 | 无（终态行占用键，不新增行） | 同班同学员第 2 行 | `API-055` / `API-057` / `API-079` | `CLASS_STUDENT_DUPLICATE` `1_003_005_001` | 软删行复活 / 终态行重置 `status = 1` |
| 4 | `uk_tenant_class_course` | `edu_class_course` | 关联行 | 无 | 同班同课程第 2 行 | `API-048` / `API-049` | `CLASS_COURSE_DUPLICATE` `1_003_005_005` | `UPDATE SET deleted = b'0'` |
| 5 | `uk_tenant_lesson_student` | `edu_lesson_student` | 关联行 | 无 | 同课次同学员第 2 行 | 名单同步 / `API-137` 自动入课（无独立新增接口） | `edu_idem` | `UPDATE SET deleted = b'0'`，重置 `status = 0`、`dec_lessons = 0`、`deducted = b'0'`、`check_time = NULL`、`consume_course_id = NULL`（回到「尚未确定消费课程」，点名时重新解析） |
| 6 | `uk_tenant_lesson_teacher` | `edu_lesson_teacher` | 关联行 | 无 | 同课次同老师第 2 行 | `API-061`（改课次老师）/ `API-068` | `edu_idem` | `UPDATE SET deleted = b'0'` |
| 7 | `uk_tenant_user` | `edu_teacher` | 主数据 | 无 | 同租户同 `user_id` 第 2 行 | `API-052`（老师新增） | `TEACHER_USER_DUPLICATE` `1_003_013_002` | 不恢复 |
| 8 | `uk_tenant_period` | `edu_reconcile_batch` | 主数据 | 无 | 同租户同期次第 2 行 | `API-13x` 对账生成 | `edu_idem` | 不恢复（期次由生成器保证唯一） |
| 9 | `uk_tenant_period_account` | `edu_reconcile_snapshot` | 明细行 | 无 | 同批次同账户第 2 行 | 对账锁定 | `edu_idem` | 不恢复（快照不可复活） |
| 10 | `uk_tenant_key` | `edu_tenant_config` | 主数据 | 无 | 同租户同键第 2 行 | `API-128` 初始化 | `CONFIG_KEY_NOT_EXISTS` `1_003_012_000`（键不在注册表） | 不恢复（由初始化补齐） |
| 11 | `uk_tenant_date` | `edu_holiday` | 关联行 | 无 | 同租户同日期第 2 行 | `API-144` | `HOLIDAY_DATE_DUPLICATE` `1_003_012_003` | `UPDATE SET deleted = b'0'` 并覆盖 `name` / `type` |
| 12 | `uk_tenant_order_no` | `edu_order` | 单号 | 无 | 同租户同 `order_no` 第 2 行 | `API-0xx` 订单创建 | `edu_idem` | 不恢复（`DD` + Redis INCR，`D-07`） |
| 13 | `uk_tenant_client_token` | `edu_order` | 幂等键 | 无 | 同租户同 `client_token` 第 2 行 | 订单创建 | `EDU_IDEMPOTENT_REPEAT` `1_003_000_002` | 不恢复；返回首次结果或重复提示 |
| 14 | `uk_tenant_payment_no` | `edu_payment` | 单号 | 无 | 同租户同 `payment_no` 第 2 行 | `API-100` | `edu_idem` | 不恢复（`SK` + INCR） |
| 15 | `uk_tenant_client_token` | `edu_payment` | 幂等键 | 无 | 同租户同 `client_token` 第 2 行 | `API-100` | `EDU_IDEMPOTENT_REPEAT` `1_003_000_002` | 不恢复 |
| 16 | `uk_tenant_refund_no` | `edu_refund` | 单号 | 无 | 同租户同 `refund_no` 第 2 行 | `API-104` | `edu_idem` | 不恢复（`TK` + INCR） |
| 17 | `uk_tenant_client_token` | `edu_refund` | 幂等键 | 无 | 同租户同 `client_token` 第 2 行 | `API-104` | `EDU_IDEMPOTENT_REPEAT` `1_003_000_002` | 不恢复 |
| 18 | `uk_tenant_teacher_slot` | `edu_teacher_available` | 主数据 | 无 | 同老师同星期同时刻第 2 行 | 私教时段维护 | `edu_idem` | 不恢复 |
| 19 | `uk_tenant_biz_target_student` | `edu_reservation` | 关联行 | 无（取消行占用键） | 同目标同学员第 2 行有效约课 | `API-137` | `RESERVATION_DUPLICATE` `1_003_014_003` | 取消行原地复用（`status = 2 → 0/5`） |
| 20 | `uk_tenant_student_course_teacher` | `edu_student_course` | 关联行 | 无 | 同键第 2 行账户 | `API-100` | `ACCOUNT_DUPLICATE` `1_003_010_005`（新增） | 软删行复活 / 已退行重置 `status = 1` |
| 21 | `uk_tenant_batch_no` | `edu_account_batch` | 单号 | 无 | 同租户同批次号第 2 行 | `API-100` 入账 | `edu_idem` | 不恢复 |
| 22 | `uk_tenant_active_lesson_student_type` | `edu_lesson_consume` | 部分唯一 | 多行 `active_lesson_student_id IS NULL`（MySQL 允许多个 NULL） | 同 `active_lesson_student_id` 同 `type` 的第 2 条有效流水 | `API-080` / `API-081` | `CONSUME_DUPLICATE` `1_003_010_003` | 不恢复；撤销时置 `NULL` 释放键（`§5.2`） |
| 23 | `uk_tenant_homework_student` | `edu_homework_record` | 明细行 | 无 | 同作业同学员第 2 行 | `API-151` | `edu_idem` | `UPDATE SET deleted = b'0'` 并重置登记字段 |
| 24 | `uk_tenant_homework_target` | `edu_homework_target` | 明细行 | 无 | 同作业同对象第 2 行 | `API-150` | `EDU_IDEMPOTENT_REPEAT` `1_003_000_002` | `UPDATE SET deleted = b'0'` |

**提示语修正**：`RESERVATION_DUPLICATE` 现行文案「该学员当天已约过此时段」与唯一键口径（同目标，不是同天）不符，实现票改为「该学员已约过该课次 / 该时段」。

#### 2.12.1 「连续删除两次并重建」的预期（`AC-16-11`）

| 场景 | 第 1 轮 | 第 2 轮 | 表内行数 |
|---|---|---|---|
| 班级学员 | 入班 → 退班（`status = 3`） | 再入班（复用行 `status = 1`）→ 再退班（`status = 3`） | 始终 1 行 |
| 班级课程 | 加课 → 移除（`deleted = 1`） | 再加课（复活）→ 再移除（`deleted = 1`） | 始终 1 行 |
| 课次学员 | 加名单 → 移出（`deleted = 1`） | 再加名单（复活）→ 再移出 | 始终 1 行 |
| 课时账户 | 购买建户 → 退课（`deleted = 1`） | 再购同课（复活）→ 再退课 | 始终 1 行 |
| 约课 | 约课 → 取消（`status = 2`） | 再约同目标（复用 `status = 0`）→ 再取消 | 始终 1 行 |
| 作业对象 | 布置 → 取消布置（`deleted = 1`） | 再布置（复活）→ 再取消 | 始终 1 行 |
| 作业记录 | 发布生成 → 移出名单（`deleted = 1`） | 再发布（复活）→ 再移出 | 始终 1 行 |
| 节假日 | 登记 → 删除（`deleted = 1`） | 再登记（复活）→ 再删除 | 始终 1 行 |

两轮退出均不报唯一键冲突；第二次退出成功后 `deleted = b'1'`（或 `status = 终态`），键仍占一行。

### 2.13 并发与幂等落点

| 编号 | 场景 | 保障 | 结果 |
|---|---|---|---|
| `C-01` | 同一点名行 20 并发扣课 | 唯一键 `uk_tenant_active_lesson_student_type` + `deducted` 条件更新 | 只有 1 条有效扣课流水，其余命中唯一键 → `CONSUME_DUPLICATE` `1_003_010_003` |
| `C-02` | 账户余额并发扣减 | `version` 乐观锁 + 重试 3 次 | 3 次仍失败 → `EDU_CONCURRENT_CONFLICT` `1_003_000_001` |
| 新增 | 同键账户并发创建（两笔收款） | 唯一键 + 捕获 `DuplicateKeyException` 后重查复用 | 表内 1 行；重查后仍冲突 → `ACCOUNT_DUPLICATE` |
| 新增 | 同目标并发约课 | 唯一键 + ⑤ 判定 | 1 行有效；后到者 `RESERVATION_DUPLICATE` |
| 新增 | 配置并发保存（两人改同组） | 后写覆盖（`UPDATE ... WHERE config_key = ?`），无版本号 | 最后一次生效；本票不引入配置版本号 |
| 新增 | 恢复并发（同键两次入班） | 唯一键 + 条件更新（`WHERE id = ? AND (deleted = b'1' OR status IN (2,3))`），按影响行数判定 | 一次成功，二次命中重复校验 |

### 2.14 接口与权限点对照（本票涉及）

| 接口 | 权限点 | 编号 |
|---|---|---|
| `API-037` / `API-038` | `edu:course:create` / `edu:course:update` | `PERM-036` / `PERM-041` |
| `API-048` / `API-049` / `API-055` / `API-056` / `API-057` / `API-079` | `edu:class:create` / `edu:class:update` | `PERM-042` / `PERM-044` |
| `API-060` / `API-061` / `API-066` | `edu:lesson:create` / `edu:lesson:update` | `PERM-045` / `PERM-047` |
| `API-073` / `API-074` / `API-078` | `edu:schedule:create` / `edu:schedule:update` | `PERM-055` / `PERM-057` |
| `API-080` / `API-081` / `API-083` | `edu:attendance:check` / `edu:attendance:revoke` | `PERM-048` / `PERM-049` |
| `API-100` | `edu:payment:create` | `PERM-064` |
| `API-126` | `edu:config:query` | `PERM-021` |
| `API-127` | 5 写权限之一 + `edu:config:query` | `PERM-082`–`PERM-086` |
| `API-128` | `edu:config:update`（超管专属） | `PERM-076` |
| `API-137` / `API-139` | `edu:reservation:update` | `PERM-051` |
| `API-144` / `API-145` | `edu:holiday:update` | `PERM-078` |
| `API-149` / `API-150` / `API-151` | `edu:homework:publish` | `PERM-080` |

### 2.15 新增错误码登记（3 条，写入 `cross/04-errors.md`）

| 常量名 | 编号 | 提示文案 | 分组 | 抛出接口 |
|---|---|---|---|---|
| `CONSUME_COURSE_REQUIRED` | `1_003_006_014` | 该学员尚未确定消费课程，请先指定课程后再点名 | 排课 | `API-080` / `API-081`（`§2.6.1`） |
| `ACCOUNT_DUPLICATE` | `1_003_010_005` | 该学员该课程下的课时账户已存在 | 账户 | `API-100`（`§2.7`） |
| `CONFIG_READONLY` | `1_003_012_004` | 该项配置为只读，不可修改 | 设置 | `API-127`（`§2.2`） |

编号连续性：`1_003_006_014` 接 006 段现有最大 `1_003_006_013`；`1_003_010_005` 接 010 段现有最大 `1_003_010_004`；`1_003_012_004` 接 012 段现有最大 `1_003_012_003`。三条均不改既有条目的码值与含义（`§8`）。

## 3. 数据模型

### 3.1 32 张表全量清单（`TBL-01`–`TBL-32`）

| 编号 | 表名 | 模块 | 本票动作 | 唯一键 | 多租户与校区 |
|---|---|---|---|---|---|
| `TBL-01` | `edu_follow_up` | 01 线索 | 不改 | 无 | `tenant_id` NOT NULL；无校区列 |
| `TBL-02` | `edu_trial` | 01 线索 | 不改 | 无 | 同上 |
| `TBL-03` | `edu_student` | 02 学员 | 不改 | 无 | 同上 |
| `TBL-04` | `edu_student_guardian` | 02 学员 | 不改 | 无 | 同上 |
| `TBL-05` | `edu_course` | 03 课程 | **改 DDL**：删 `total_lessons`；`dec_lessons` 注释补「终点层，不可为 0」 | `uk_tenant_code` | 同上 |
| `TBL-06` | `edu_course_price` | 03 课程 | 不改 | `uk_tenant_course_name` | 同上 |
| `TBL-07` | `edu_class` | 04 班级 | **改 DDL**：5 列注释改内置默认 / 实值口径 | 无 | 同上 |
| `TBL-08` | `edu_class_student` | 04 班级 | 仅行为口径（恢复 + 终态复用） | `uk_tenant_class_student` | 同上 |
| `TBL-09` | `edu_lesson` | 05 排课 | **改 DDL**：`dec_count` / `course_id` 注释 | 无 | 同上 |
| `TBL-10` | `edu_schedule_plan` | 05 排课 | **改 DDL**：`class_id` 改可空；`dec_lessons` 默认 `0.0` + 注释 | 无 | 同上 |
| `TBL-11` | `edu_schedule_rule` | 05 排课 | 不改 | 无 | 同上 |
| `TBL-12` | `edu_lesson_student` | 06 点名 | **改 DDL**：`consume_course_id` 改 `NULL DEFAULT NULL`；另 2 列注释 | `uk_tenant_lesson_student` | 同上 |
| `TBL-13` | `edu_lesson_teacher` | 06 点名 | 不改 | `uk_tenant_lesson_teacher` | 同上 |
| `TBL-14` | `edu_teacher` | 07 老师 | 不改 | `uk_tenant_user` | 同上 |
| `TBL-15` | `edu_order` | 08 订单 | 不改 | `uk_tenant_order_no`、`uk_tenant_client_token` | 同上 |
| `TBL-16` | `edu_order_item` | 08 订单 | 不改 | 无 | 同上 |
| `TBL-17` | `edu_payment` | 08 订单 | 不改 | `uk_tenant_payment_no`、`uk_tenant_client_token` | 同上 |
| `TBL-18` | `edu_refund` | 08 订单 | 不改 | `uk_tenant_refund_no`、`uk_tenant_client_token` | 同上 |
| `TBL-19` | `edu_student_course` | 09 账户 | **改 DDL**：`teacher_id` 注释补「合法业务维度，不改 NULL」 | `uk_tenant_student_course_teacher` | 同上 |
| `TBL-20` | `edu_account_batch` | 09 账户 | 不改 | `uk_tenant_batch_no` | 同上 |
| `TBL-21` | `edu_lesson_consume` | 09 账户 | 不改（索引缺陷登记 `RISK-28`） | `uk_tenant_active_lesson_student_type` | 同上 |
| `TBL-22` | `edu_reconcile_batch` | 10 对账 | 不改 | `uk_tenant_period` | 同上 |
| `TBL-23` | `edu_reconcile_snapshot` | 10 对账 | 不改 | `uk_tenant_period_account` | 同上 |
| `TBL-24` | `edu_tenant_config` | 11 设置 | 仅行为口径（只读项 + 5 组写权限） | `uk_tenant_key` | 同上 |
| `TBL-25` | `edu_import_log` | 11 设置 | 不改 | 无 | 同上 |
| `TBL-26` | `edu_class_course` | 04 班级 | 仅行为口径（差量 + 复活） | `uk_tenant_class_course` | 同上 |
| `TBL-27` | `edu_reservation` | 14 约课 | 仅行为口径（取消后复用） | `uk_tenant_biz_target_student` | 同上 |
| `TBL-28` | `edu_teacher_available` | 12 私教 | 不改 | `uk_tenant_teacher_slot` | 同上 |
| `TBL-29` | `edu_holiday` | 11 设置 | **改 DDL**：唯一键去 `deleted` | `uk_tenant_date`（改） | 同上 |
| `TBL-30` | `edu_homework` | 15 作业 | 不改 | 无 | 同上 |
| `TBL-31` | `edu_homework_record` | 15 作业 | **改 DDL**：唯一键去 `deleted` | `uk_tenant_homework_student`（改） | 同上 |
| `TBL-32` | `edu_homework_target` | 15 作业 | **改 DDL**：唯一键去 `deleted` | `uk_tenant_homework_target`（改） | 同上 |

### 3.2 变更表字段明细

**共用列（13 张表全部具备，本节各表不再重复列出）**：

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除（`TBL-29` / `TBL-31` / `TBL-32` 起不再进唯一键） |
| `tenant_id` | `bigint` | NO | `0` | 租户编号（继承 `TenantBaseDO`） |

#### 3.2.1 `TBL-05` `edu_course`

- 多租户与校区字段：`tenant_id`（见共用列）；无校区列（一校区 = 一租户，`D-02`）
- DO：`CourseDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 变更 | 说明 |
|---|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL`（自增） | — | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | — | 课程名称 |
| `code` | `varchar(50)` | YES | `NULL` | — | 课程编码，租户内唯一 |
| `class_type` | `tinyint` | NO | `2` | — | 1 一对一 / 2 班课 |
| `deduct_mode` | `tinyint` | NO | `1` | — | 1 按课时 / 2 按天 |
| ~~`total_lessons`~~ | ~~`decimal(6,1)`~~ | — | — | **删除** | 死列（`D-61`）：注释自述「历史字段」，口径以课次 `dec_count` 为准；保留必被填、被读 |
| `lesson_minutes` | `int` | NO | `45` | — | 单次课时长（分钟） |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | — | 课时单价 |
| `valid_days` | `int` | NO | `0` | — | 有效期天数，0 = 永久 |
| `status` | `tinyint` | NO | `0` | — | 0 启用 / 1 停用 |
| `sort` | `int` | NO | `0` | — | 排序 |
| `description` | `varchar(500)` | YES | `NULL` | — | 课程说明 |
| `max_students` | `int` | NO | `0` | — | 私教人数上限 1/2/3；0 = 按班级容量 |
| `dec_lessons` | `decimal(4,1)` | NO | `1.0` | 注释 | 默认每次扣课时数；**扣课六层优先级的终点层（L6），必须 > 0**（`§6.4`） |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_code` | `tenant_id`, `code` |
| 普通 | `idx_tenant_status` | `tenant_id`, `status` |

#### 3.2.2 `TBL-07` `edu_class`

- 多租户与校区字段：`tenant_id`；无校区列

| 字段名 | 类型 | 可空 | 默认值 | 变更 | 说明 |
|---|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | — | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | — | 班级名称 |
| `teacher_id` | `bigint` | YES | `NULL` | — | 班主任 / 授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | — | 教室 |
| `capacity` | `int` | NO | `20` | — | 容量 |
| `deduct_lessons` | `decimal(4,1)` | NO | `0.0` | 注释 | 每次扣减课时；0 = **继承课程** `dec_lessons`（L5） |
| `teach_lessons` | `decimal(4,1)` | NO | `0.0` | 注释 | 每次授课课时（课酬结算口径）；0 = **内置默认 1.0** |
| `lesson_minutes` | `int` | NO | `0` | 注释 | 单次上课时长；0 = **继承课程** `lesson_minutes` |
| `min_open_students` | `int` | NO | `0` | 注释 | 开课人数下限；0 = 不限制（该列 0 即最终值，无继承层） |
| `leave_deduct_mode` | `tinyint` | NO | `0` | 注释 | 请假扣课：0 不扣 / 1 扣 / 2 部分免扣；**`2` 的免扣比例 = 50%，系统内置常量，不可配置，改这个数需要发版**（不取课程） |
| `absent_deduct` | `bit(1)` | NO | `b'1'` | 注释 | 未到是否扣课：1 扣（内置默认）/ 0 不扣（`D-05`） |
| `allow_online_select` | `bit(1)` | NO | `b'0'` | — | 是否允许被约 / 被选（`D-33`） |
| `capacity_overflow` | `tinyint` | NO | `0` | 注释 | 超额限制：**0 = 不可超额（默认）/ 1 = 可超额且不设比例上限**；班级级 opt-in，全局默认不可超额（不取课程） |
| `status` | `tinyint` | NO | `0` | — | 0 招生中 / 1 开课中 / 2 已结课 / 3 已取消 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_status` | `tenant_id`, `status` |

**收窄后的口径**：8 项教学参数中**只有 3 项**保留「班级覆盖课程」语义——`deduct_lessons` → `edu_course.dec_lessons`、`lesson_minutes` → `edu_course.lesson_minutes`、`allow_online_select`（班级自足，不涉及课程）。其余 5 项按本表注释取值（`FR-16-06` / `AC-16-05`）。

#### 3.2.3 `TBL-08` `edu_class_student`

- 多租户与校区字段：`tenant_id`；无校区列

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `consume_course_id` | `bigint` | NO | `0` | 默认消费课程；**0 = 未指定（哨兵），点名时按 `§2.6.1` 三级解析；保留 `0` 不改为 `NULL`**（`§1.3` `#1`） |
| `reason` | `tinyint` | NO | `1` | 入班原因：1 报名 / 2 补课 / 3 试听 / 4 转班 |
| `join_date` | `date` | NO | `NULL` | 入班日期（恢复时刷新为本次入班日） |
| `quit_date` | `date` | YES | `NULL` | 退班 / 转班日期（恢复时清空） |
| `status` | `tinyint` | NO | `1` | 1 在读 / 2 已转出 / 3 已退班（终态行保留，可重置为 1） |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_class_student` | `tenant_id`, `class_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |

#### 3.2.4 `TBL-26` `edu_class_course`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 该班该课程每次扣课数；0 = 继承下一层（L4，优先级最高的一层配置） |
| `sort` | `int` | NO | `0` | 排序 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_class_course` | `tenant_id`, `class_id`, `course_id` |
| 普通 | `idx_tenant_course` | `tenant_id`, `course_id` |

#### 3.2.5 `TBL-09` `edu_lesson`

| 字段名 | 类型 | 可空 | 默认值 | 变更 | 说明 |
|---|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | — | 编号 |
| `class_id` | `bigint` | YES | `NULL` | — | 班级编号；为空 = 私教课或临时课 |
| `schedule_id` | `bigint` | YES | `NULL` | — | 排课计划编号；手工排课为空 |
| `course_id` | `bigint` | NO | `NULL` | 注释 | 课程编号（冗余快照）；写入时必须在班级课程集合内，历史值不回写（`D-59`） |
| `dec_count` | `decimal(4,1)` | NO | `1.0` | 注释 | 本次应扣课时数；**生成时按 `§6.4` 算出的结果值，落库恒 > 0**，不接受入参直接赋值 |
| `on_trial` | `bit(1)` | NO | `b'0'` | — | 是否试听课次 |
| `teacher_id` | `bigint` | YES | `NULL` | — | 授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | — | 教室 |
| `lesson_date` | `date` | NO | `NULL` | — | 上课日期 |
| `start_time` | `time` | NO | `NULL` | — | 开始时间 |
| `end_time` | `time` | NO | `NULL` | — | 结束时间 |
| `seq_no` | `int` | YES | `NULL` | — | 第几次课 |
| `status` | `tinyint` | NO | `0` | — | 0 待上课 / 1 已上课 / 2 已取消 / 3 已停课 |
| `source` | `tinyint` | NO | `1` | — | 1 手工 / 2 批量 / 3 调课 |
| `remark` | `varchar(500)` | YES | `NULL` | — | 备注 |
| `open_reserve` | `bit(1)` | NO | `b'0'` | — | 是否开放约课（`D-35`） |
| `reserve_capacity` | `int` | NO | `0` | — | 可约人数上限；0 = 取班级容量 |
| `max_per_student` | `int` | NO | `1` | — | 每名学员本课次可约次数上限 |
| `min_students` | `int` | NO | `0` | — | 最低开课人数；0 = 取班级 `min_open_students`（`D-36`） |
| `conflict_flag` | `bit(1)` | NO | `b'0'` | — | 是否带冲突保存（`D-32`） |
| `conflict_detail` | `varchar(1000)` | YES | `NULL` | — | 冲突明细快照 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_class_date` | `tenant_id`, `class_id`, `lesson_date` |
| 普通 | `idx_tenant_teacher_date` | `tenant_id`, `teacher_id`, `lesson_date` |
| 普通 | `idx_tenant_date_status` | `tenant_id`, `lesson_date`, `status` |

#### 3.2.6 `TBL-10` `edu_schedule_plan`

| 字段名 | 类型 | 可空 | 默认值 | 变更 | 说明 |
|---|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | — | 编号 |
| `class_id` | `bigint` | YES | `NULL` | **可空性 + 注释** | 班级编号；为空 = 私教 / 无班计划（原 `NOT NULL DEFAULT 0`） |
| `course_id` | `bigint` | NO | `NULL` | — | 课程编号 |
| `name` | `varchar(100)` | NO | `NULL` | — | 计划名称 |
| `start_date` | `date` | NO | `NULL` | — | 计划开始日期 |
| `end_date` | `date` | NO | `NULL` | — | 计划结束日期 |
| `dec_lessons` | `decimal(4,1)` | NO | **`0.0`** | **默认值 + 注释** | 每次扣课时数（L3）；**0 = 继承下一层**，不再默认 `1.0` |
| `lesson_count` | `int` | NO | `0` | — | 预排课次数量 |
| `exclude_holiday` | `bit(1)` | NO | `b'0'` | — | 是否排除节假日 |
| `conflict_result` | `varchar(1000)` | YES | `NULL` | — | 生成时冲突检查结果摘要 |
| `status` | `tinyint` | NO | `0` | — | 0 草稿 / 1 已生成 / 2 已停用 |
| `remark` | `varchar(500)` | YES | `NULL` | — | 备注 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_class` | `tenant_id`, `class_id`, `status` |
| 普通 | `idx_tenant_course` | `tenant_id`, `course_id` |

#### 3.2.7 `TBL-12` `edu_lesson_student`

| 字段名 | 类型 | 可空 | 默认值 | 变更 | 说明 |
|---|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | — | 编号 |
| `lesson_id` | `bigint` | NO | `NULL` | — | 课次编号 |
| `class_id` | `bigint` | YES | `NULL` | — | 班级编号；为空 = 补课 / 调课生 |
| `student_id` | `bigint` | NO | `NULL` | — | 学员编号 |
| `consume_course_id` | `bigint` | YES | `NULL` | 注释 | 实际消费课程；**本票由 `NOT NULL DEFAULT 0` 改 `NULL DEFAULT NULL`**，`NULL` = 尚未确定消费课程；点名成功时必须写真实 `course_id`，否则返回 `CONSUME_COURSE_REQUIRED` `1_003_006_014`（`§2.6.1`） |
| `consume_teacher_id` | `bigint` | NO | `0` | 注释 | 实际消费老师；**0 = 班课共用账户，是合法业务值**（`D-16`） |
| `status` | `tinyint` | NO | `0` | — | 0 未点名 / 1 出勤 / 2 缺勤 / 3 请假 / 4 补课 |
| `join_reason` | `tinyint` | NO | `1` | — | 1 班级名单 / 2 约课 / 3 补课 / 4 调课（`D-35`） |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 注释 | 实扣课时数；**结果值**，点名时按 `§6.4` 写入，不参与配置继承 |
| `deducted` | `bit(1)` | NO | `b'0'` | — | 是否已扣课 |
| `check_time` | `datetime` | YES | `NULL` | — | 点名时间 |
| `operator_id` | `bigint` | YES | `NULL` | — | 操作人 |
| `score` | `tinyint` | YES | `NULL` | — | 课堂评分 1–5 |
| `evaluation` | `varchar(200)` | YES | `NULL` | — | 课堂评价 |
| `remark` | `varchar(200)` | YES | `NULL` | — | 备注 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_lesson_student` | `tenant_id`, `lesson_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |
| 普通 | `idx_tenant_class` | `tenant_id`, `class_id` |

#### 3.2.8 `TBL-19` `edu_student_course`

| 字段名 | 类型 | 可空 | 默认值 | 变更 | 说明 |
|---|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | — | 编号 |
| `student_id` | `bigint` | NO | `NULL` | — | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | — | 课程编号 |
| `teacher_id` | `bigint` | NO | `0` | 注释 | 授课老师；**0 = 班课共用账户，是合法业务维度，不改 `NULL`**；进 `uk_tenant_student_course_teacher`，`0` 参与唯一性判定（`D-16` / `§1.3` `#5`） |
| `sale_mode` | `tinyint` | NO | `1` | — | 1 课时包 / 2 周期班 / 3 一对一 |
| `total_lessons` | `decimal(8,1)` | NO | `0.0` | — | 累计入账课时（含赠送） |
| `consumed_lessons` | `decimal(8,1)` | NO | `0.0` | — | 已消耗课时 |
| `refunded_lessons` | `decimal(8,1)` | NO | `0.0` | — | 退费作废课时 |
| `expired_lessons` | `decimal(8,1)` | NO | `0.0` | — | 过期作废课时 |
| `remaining_lessons` | `decimal(8,1)` | NO | `0.0` | — | 剩余课时（负数 = 欠课时） |
| `negative_since` | `date` | YES | `NULL` | — | 首次转负日期，余额回正时清空 |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | — | 最近一次实付单价 |
| `status` | `tinyint` | NO | `1` | — | 1 有效 / 2 已耗尽 / 3 已过期 / 4 已退 / 5 冻结 |
| `version` | `int` | NO | `0` | — | 乐观锁版本（`D-08`） |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_student_course_teacher` | `tenant_id`, `student_id`, `course_id`, `teacher_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |
| 普通 | `idx_tenant_valid` | `tenant_id`, `status`, `remaining_lessons` |

#### 3.2.9 `TBL-24` `edu_tenant_config`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | 编号 |
| `config_key` | `varchar(100)` | NO | `NULL` | 配置键；只接受 `§6.2` 的 28 个键 |
| `config_group` | `varchar(50)` | NO | `''` | 配置分组（10 组，见 `§6.2`） |
| `value` | `varchar(500)` | NO | `NULL` | 配置值；`dashboard.show-finance` 自本票起只读 |
| `remark` | `varchar(500)` | YES | `NULL` | 说明 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_key` | `tenant_id`, `config_key` |

#### 3.2.10 `TBL-27` `edu_reservation`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | 编号 |
| `biz_type` | `tinyint` | NO | `1` | 1 班级约课 / 2 私教约课（`D-34`） |
| `target_id` | `bigint` | NO | `0` | 约课目标；**0 = 未指定（哨兵），落库前必须是真实 id**；进 `uk_tenant_biz_target_student`，`0` 参与唯一性判定（`§1.3` `#6`） |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `0` | 课程编号；0 = 未确定课程 |
| `teacher_id` | `bigint` | NO | `0` | 老师编号；0 = 班级约课取课次老师 |
| `reserve_date` | `date` | NO | `NULL` | 约课日期（复用时刷新） |
| `start_time` | `time` | NO | `NULL` | 开始时间（复用时刷新） |
| `end_time` | `time` | NO | `NULL` | 结束时间（复用时刷新） |
| `channel` | `tinyint` | NO | `1` | 1 机构代约 / 2 家长自助 / 3 小程序 / 4 开放接口（首发只产生 1） |
| `status` | `tinyint` | NO | `0` | 0 待确认 / 1 已确认 / 2 已取消 / 3 已上课 / 4 爽约 / 5 待审核 |
| `lesson_id` | `bigint` | NO | `0` | 成课后生成的课次；0 = 尚未成课（复用时重置为 0） |
| `approve_time` | `datetime` | YES | `NULL` | 审核通过时间（复用时清空） |
| `cancel_time` | `datetime` | YES | `NULL` | 取消时间（复用时清空） |
| `operator_id` | `bigint` | NO | `0` | 操作人；0 = 系统自动生成 |
| `operator_type` | `tinyint` | NO | `1` | 1 员工 / 2 家长 / 3 学员本人 |
| `remark` | `varchar(200)` | YES | `NULL` | 备注 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_biz_target_student` | `tenant_id`, `biz_type`, `target_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id`, `reserve_date` |
| 普通 | `idx_tenant_biz_date` | `tenant_id`, `biz_type`, `reserve_date`, `status` |

#### 3.2.11 `TBL-29` `edu_holiday`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | 编号 |
| `holiday_date` | `date` | NO | `NULL` | 停课日期 |
| `name` | `varchar(32)` | NO | `NULL` | 名称 |
| `type` | `tinyint` | NO | `2` | 1 法定节假日 / 2 机构自定义停课 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_date` | `tenant_id`, `holiday_date`（**去掉 `deleted`**） |

#### 3.2.12 `TBL-31` `edu_homework_record`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | 编号 |
| `homework_id` | `bigint` | NO | `NULL` | 作业编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `status` | `tinyint` | NO | `0` | 0 未交 / 1 已交 / 2 已批改 |
| `submit_time` | `datetime` | YES | `NULL` | 老师标记已交时间 |
| `score` | `decimal(5,1)` | YES | `NULL` | 批改得分 0.0–100.0 |
| `remark` | `varchar(255)` | YES | `''` | 批改评语 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_homework_student` | `tenant_id`, `homework_id`, `student_id`（**去掉 `deleted`**） |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |

#### 3.2.13 `TBL-32` `edu_homework_target`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | 自增 | 编号 |
| `homework_id` | `bigint` | NO | `NULL` | 作业编号 |
| `target_type` | `tinyint` | NO | `NULL` | 1 班级 / 2 学员 |
| `target_id` | `bigint` | NO | `NULL` | `target_type = 1` 指向 `edu_class.id`，`= 2` 指向 `edu_student.id` |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_homework_target` | `tenant_id`, `homework_id`, `target_type`, `target_id`（**去掉 `deleted`**） |
| 普通 | `idx_tenant_target` | `tenant_id`, `target_type`, `target_id` |

### 3.3 唯一键全量清单（24 条）与变更

| # | 唯一键 | 表 | 列 | 本票 |
|---|---|---|---|---|
| 1 | `uk_tenant_code` | `edu_course` | `tenant_id`, `code` | 不变 |
| 2 | `uk_tenant_course_name` | `edu_course_price` | `tenant_id`, `course_id`, `name` | 不变 |
| 3 | `uk_tenant_class_student` | `edu_class_student` | `tenant_id`, `class_id`, `student_id` | 不变（恢复口径） |
| 4 | `uk_tenant_class_course` | `edu_class_course` | `tenant_id`, `class_id`, `course_id` | 不变（恢复口径） |
| 5 | `uk_tenant_lesson_student` | `edu_lesson_student` | `tenant_id`, `lesson_id`, `student_id` | 不变（恢复口径） |
| 6 | `uk_tenant_lesson_teacher` | `edu_lesson_teacher` | `tenant_id`, `lesson_id`, `teacher_id` | 不变（恢复口径） |
| 7 | `uk_tenant_user` | `edu_teacher` | `tenant_id`, `user_id` | 不变 |
| 8 | `uk_tenant_period` | `edu_reconcile_batch` | `tenant_id`, `period` | 不变 |
| 9 | `uk_tenant_period_account` | `edu_reconcile_snapshot` | `tenant_id`, `period`, `student_course_id` | 不变 |
| 10 | `uk_tenant_key` | `edu_tenant_config` | `tenant_id`, `config_key` | 不变 |
| 11 | `uk_tenant_date` | `edu_holiday` | `tenant_id`, `holiday_date`, ~~`deleted`~~ | **改：去 `deleted`** |
| 12 | `uk_tenant_order_no` | `edu_order` | `tenant_id`, `order_no` | 不变 |
| 13 | `uk_tenant_client_token` | `edu_order` | `tenant_id`, `client_token` | 不变 |
| 14 | `uk_tenant_payment_no` | `edu_payment` | `tenant_id`, `payment_no` | 不变 |
| 15 | `uk_tenant_client_token` | `edu_payment` | `tenant_id`, `client_token` | 不变 |
| 16 | `uk_tenant_refund_no` | `edu_refund` | `tenant_id`, `refund_no` | 不变 |
| 17 | `uk_tenant_client_token` | `edu_refund` | `tenant_id`, `client_token` | 不变 |
| 18 | `uk_tenant_teacher_slot` | `edu_teacher_available` | `tenant_id`, `teacher_id`, `week_day`, `start_time` | 不变 |
| 19 | `uk_tenant_biz_target_student` | `edu_reservation` | `tenant_id`, `biz_type`, `target_id`, `student_id` | 不变（终态行复用） |
| 20 | `uk_tenant_student_course_teacher` | `edu_student_course` | `tenant_id`, `student_id`, `course_id`, `teacher_id` | 不变（恢复口径） |
| 21 | `uk_tenant_batch_no` | `edu_account_batch` | `tenant_id`, `batch_no` | 不变 |
| 22 | `uk_tenant_active_lesson_student_type` | `edu_lesson_consume` | `tenant_id`, `active_lesson_student_id`, `type` | 不变（部分唯一，靠 `NULL` 放行） |
| 23 | `uk_tenant_homework_student` | `edu_homework_record` | `tenant_id`, `homework_id`, `student_id`, ~~`deleted`~~ | **改：去 `deleted`** |
| 24 | `uk_tenant_homework_target` | `edu_homework_target` | `tenant_id`, `homework_id`, `target_type`, `target_id`, ~~`deleted`~~ | **改：去 `deleted`** |

**部分唯一键 #22 的成立条件（写死）**：`active_lesson_student_id` 可空；`status = 1` 时写 `= lesson_student_id`，`status = 2 已撤销` 时置 `NULL`。MySQL 8 的唯一索引允许多个 `NULL`，因此「一条点名行只允许一条有效扣课流水」由该键保证，撤销后可再次扣课（`§5.2`）。

### 3.4 索引变更与可空列可用性

| 索引 | 表 | 列 | 本票 |
|---|---|---|---|
| `idx_tenant_class_date` | `edu_lesson` | `tenant_id`, `class_id`, `lesson_date` | 不变；`class_id IS NULL` 查询可用该索引（`IS NULL` 属可索引谓词），见下 |
| `idx_tenant_class` | `edu_schedule_plan` | `tenant_id`, `class_id`, `status` | 不变；`class_id` 改可空后仍可用 |
| `idx_tenant_batch_time` | `edu_lesson_consume` | `tenant_id`, `batch_id`, `occurred_time` | **缺陷，不改**（`RISK-28`） |

**可空列进索引后的三条口径（`D-63`）**：

1. `class_id IS NULL` 可用 `idx_tenant_class_date` / `idx_tenant_class`（最左前缀 `tenant_id` 参与等值，第二列 `IS NULL` 可走索引）。
2. 只按日期查课表（不带 `class_id`）走 `idx_tenant_date_status`，不依赖上面两条索引；不为 `NULL` 场景新增索引。
3. 可空列不参与唯一键，`NULL` 不影响任何唯一性判定；本票不把任何可空列加入唯一键。

### 3.5 PRD 字段清单逐项对应

| PRD 位置 | PRD 字段 | 表.列 | 设计处理 |
|---|---|---|---|
| §2.3 | `edu_lesson.class_id` | `TBL-09.class_id` | 已是 `NULL` 口径，注释沿用 |
| §2.3 | `edu_schedule_plan.class_id` | `TBL-10.class_id` | 改 `NULL DEFAULT NULL` |
| §2.3 | `edu_lesson.course_id` | `TBL-09.course_id` | 注释 + `D-59` 三事件 |
| §2.3 | `edu_lesson.dec_count` | `TBL-09.dec_count` | 结果值口径 + `§6.4` |
| §2.3 | `edu_schedule_plan.dec_lessons` | `TBL-10.dec_lessons` | 默认 `0.0` = 继承 |
| §3.3 | `edu_class.deduct_lessons` | `TBL-07.deduct_lessons` | 保留覆盖语义（L5） |
| §3.3 | `edu_class.teach_lessons` | `TBL-07.teach_lessons` | 0 = 内置默认 1.0 |
| §3.3 | `edu_class.lesson_minutes` | `TBL-07.lesson_minutes` | 保留覆盖语义 |
| §3.3 | `edu_class.min_open_students` | `TBL-07.min_open_students` | 0 = 不限制（实值） |
| §3.3 | `edu_class.leave_deduct_mode` | `TBL-07.leave_deduct_mode` | 0/1/2 实值；2 的免扣比例 = 50%，系统内置常量，不可配置，改这个数需要发版 |
| §3.3 | `edu_class.absent_deduct` | `TBL-07.absent_deduct` | 1 扣（默认）/ 0 不扣 |
| §3.3 | `edu_class.capacity_overflow` | `TBL-07.capacity_overflow` | 0 = 不可超额（默认）/ 1 = 可超额且不设比例上限；班级级 opt-in |
| §3.3 | `edu_class.allow_online_select` | `TBL-07.allow_online_select` | 班级自足，不涉及课程 |
| §3.3 | `edu_class_course.dec_lessons` | `TBL-26.dec_lessons` | L4，最高优先级配置层 |
| §4.3 | `edu_lesson_student.consume_course_id` | `TBL-12.consume_course_id` | **改 `NULL DEFAULT NULL`**；`NULL` = 尚未确定消费课程，点名时必须为真实课程，否则 `CONSUME_COURSE_REQUIRED` `1_003_006_014`（`§2.6.1`） |
| §4.3 | `edu_lesson_student.consume_teacher_id` | `TBL-12.consume_teacher_id` | 保留 0 = 班课共用账户 |
| §4.3 | `edu_lesson_student.dec_lessons` | `TBL-12.dec_lessons` | 结果值 |
| §4.3 | `edu_lesson_student.class_id` | `TBL-12.class_id` | 已是 `NULL` 口径 |
| §5.3 | `edu_student_course.teacher_id` | `TBL-19.teacher_id` | 保留 0 |
| §5.3 | `edu_student_course.student_id` / `course_id` | `TBL-19` | 不变 |
| §5.3 | `edu_student_course.remaining_lessons` | `TBL-19.remaining_lessons` | 不变（各有效批次之和） |
| §5.3 | `edu_student_course.version` | `TBL-19.version` | 乐观锁（`D-08`） |
| §6.3 | `edu_reservation.biz_type` | `TBL-27.biz_type` | 不变 |
| §6.3 | `edu_reservation.target_id` | `TBL-27.target_id` | 保留 0，落库前必须真实 |
| §6.3 | `edu_reservation.course_id` | `TBL-27.course_id` | 保留 0 = 未确定 |
| §6.3 | `edu_reservation.teacher_id` | `TBL-27.teacher_id` | 保留 0 |
| §6.3 | `edu_reservation.lesson_id` | `TBL-27.lesson_id` | 保留 0 = 未成课 |
| §6.3 | `edu_reservation.operator_id` | `TBL-27.operator_id` | 保留 0 = 系统 |
| §6.3 | `edu_reservation.status` | `TBL-27.status` | `§5.4` 状态机 |
| §7.3 | `edu_tenant_config.config_key` | `TBL-24.config_key` | 28 键白名单 |
| §7.3 | `edu_tenant_config.config_group` | `TBL-24.config_group` | 10 组 |
| §7.3 | `edu_tenant_config.value` | `TBL-24.value` | `dashboard.show-finance` 只读 |
| §8.3 | `edu_homework_target.target_type` / `target_id` | `TBL-32` | 唯一键去 `deleted` |
| §8.3 | `edu_homework_student.student_id` | `TBL-31.student_id` | 唯一键去 `deleted` |
| §8.3 | `deleted` | 全部 32 张表 | 不再进唯一键 |
| §9.3 | `edu_course.total_lessons` | `TBL-05` | 删除 |
| §9.3 | `edu_course.dec_lessons` | `TBL-05.dec_lessons` | L6 终点，> 0 |
| §9.3 | `edu_course.lesson_minutes` | `TBL-05.lesson_minutes` | 不变 |
| §9.3 | `edu_course.max_students` | `TBL-05.max_students` | 不变 |

### 3.6 迁移注记（`M27`–`M29`，各三段）

**前提**：表尚未建（代码生成器未跑），因此三条注记的「存量数据」段一律为「空表」。三条注记按顺序执行，均可重复执行（先查 `INFORMATION_SCHEMA`）。

#### `M27` 唯一键去 `deleted`（`TBL-29` / `TBL-31` / `TBL-32`）

| 段 | 内容 |
|---|---|
| 存量数据处理 | 若已有数据：按 `(tenant_id, <业务键>)` 分组保留 `deleted = b'0'` 的行，`deleted = b'1'` 的重复行**物理删除**并记入 `edu_import_log`（`biz_type = 'm27_dedup'`）；每组只剩 1 行 |
| 约束变更顺序 | ① 删旧唯一键 → ② 去重 → ③ 建新唯一键（不含 `deleted`）→ ④ 校验 `COUNT(*) = COUNT(DISTINCT tenant_id, <业务键>)` |
| 失败回退条件 | 任一步失败或 ④ 不等式 → 回滚事务，恢复旧唯一键，停止后续注记；不得在无唯一键状态下继续 |

#### `M28` 列定义与注释（`TBL-05` / `TBL-07` / `TBL-09` / `TBL-10` / `TBL-12` / `TBL-19`）

| 段 | 内容 |
|---|---|
| 存量数据处理 | `edu_course.total_lessons` 有非 0 值时，先把值写入 `edu_import_log.fail_detail`（`biz_type = 'm28_total_lessons'`）留档，再删列；`edu_schedule_plan.class_id`、`edu_lesson_student.consume_course_id` 两列先把存量 `0` 更新为 `NULL`（表为空时该步影响 0 行）；其余为 `MODIFY COLUMN` 注释与默认值，不动数据 |
| 约束变更顺序 | ① `edu_schedule_plan.class_id` 存量 `0 → NULL` → ② `MODIFY COLUMN class_id bigint NULL DEFAULT NULL` → ③ `edu_lesson_student.consume_course_id` 存量 `0 → NULL` → ④ `MODIFY COLUMN consume_course_id bigint NULL DEFAULT NULL` → ⑤ `MODIFY COLUMN edu_schedule_plan.dec_lessons decimal(4,1) NOT NULL DEFAULT 0.0` → ⑥ 逐列 `MODIFY COLUMN ... COMMENT`（班级 5 列、课次 2 列、课次学员 3 列、账户 1 列、课程 1 列）→ ⑦ `ALTER TABLE edu_course DROP COLUMN total_lessons`（放最后，先留档） |
| 失败回退条件 | ② 或 ④ 失败 → 跳过后续并保留 `0` 口径（功能不受影响，只留双写法）；⑦ 失败 → 保留列并改注释为「废弃，不参与任何计算」（`D-61` 的备选路径），其余步骤不受影响 |

#### `M29` 权限点与菜单（5 个写权限）

| 段 | 内容 |
|---|---|
| 存量数据处理 | 已授予 `edu:config:update` 的角色：保留不动（该权限降级后不再控制写入，留着不产生写能力）；已存在的 5 个新权限行按 `ON DUPLICATE KEY UPDATE` 幂等写入 |
| 约束变更顺序 | ① 插 `system_menu` 30259–30263（按钮，`parent_id = 30141`）→ ② 按 `§4.4` 给 5 个预置角色授权 → ③ 校验「每个新权限点至少 1 个角色持有」→ ④ 校验 `dashboard.show-finance` 不在任何写权限组 |
| 失败回退条件 | ① 失败 → 不授权、`API-127` 对所有非超管返回 403（安全侧失败，可接受）；② 失败 → 删除 30259–30263 并回滚授权；④ 不通过 → 停止上线，先修 `§4.2` 归属表 |

## 4. 权限点

### 4.1 新增按钮权限点（`PERM-082`–`PERM-086`，菜单 `30259`–`30263`）

| 编号 | 权限码 | 名称 | 类型 | 菜单 id | 父菜单 | 覆盖组 |
|---|---|---|---|---|---|---|
| `PERM-082` | `edu:config:account:update` | 配置·扣课与账户 | 按钮 | `30259` | `30141` | 扣课与账户（4 项） |
| `PERM-083` | `edu:config:sales:update` | 配置·线索与公有池 | 按钮 | `30260` | `30141` | 线索与公有池（2 项） |
| `PERM-084` | `edu:config:schedule:update` | 配置·排课与班级 | 按钮 | `30261` | `30141` | 排课与冲突 / 班级容量 / 试听提醒（4 项） |
| `PERM-085` | `edu:config:order:update` | 配置·订单与退费 | 按钮 | `30262` | `30141` | 订单与收款 / 退费（6 项） |
| `PERM-086` | `edu:config:reservation:update` | 配置·约课与私教 | 按钮 | `30263` | `30141` | 约课设置 / 私教设置（11 项） |

三处同步（缺一处视为未定稿）：`docs/modules/cross/02-permissions.md`（表格追加 5 行 + 角色矩阵 5 行）、`docs/modules/cross/03-menu.md`（按钮行 5 行）、`docs/modules/cross/sql/V1__edu_menu_seed.sql`（`INSERT ... ON DUPLICATE KEY UPDATE` 5 行，`type = 3`、`sort = 2..6`、`parent_id = 30141`）。

### 4.2 28 项配置逐项归属（合计 4 + 2 + 4 + 6 + 11 + 1 = 28）

| 组 | 配置项 | 默认值 | 权限点 |
|---|---|---|---|
| 扣课与账户 | `account.deduct.order` | `expire_first` | `PERM-082` |
| 扣课与账户 | `account.gift.deduct-last` | `true` | `PERM-082` |
| 扣课与账户 | `attendance.allow-negative` | `true` | `PERM-082` |
| 扣课与账户 | `account.expire.auto` | `true` | `PERM-082` |
| 线索与公有池 | `student.pool.enabled` | `true` | `PERM-083` |
| 线索与公有池 | `student.recycle.days` | `15` | `PERM-083` |
| 排课与冲突 | `lesson.conflict.mode` | `all_warn` | `PERM-084` |
| 排课与冲突 | `lesson.advance-days` | `30` | `PERM-084` |
| 班级容量 | `class.default-capacity` | `20` | `PERM-084` |
| 试听提醒 | `trial.remind.hours` | `24` | `PERM-084` |
| 订单与收款 | `order.allow-partial-pay` | `true` | `PERM-085` |
| 订单与收款 | `order.auto-create-account` | `true` | `PERM-085` |
| 订单与收款 | `order.sale-mode.strict` | `true` | `PERM-085` |
| 退费 | `refund.need-approve` | `false` | `PERM-085` |
| 退费 | `refund.max-days` | `90` | `PERM-085` |
| 退费 | `refund.base` | `paid` | `PERM-085` |
| 约课设置 | `reservation.enabled` | `false` | `PERM-086` |
| 约课设置 | `reservation.cancel-before-hours` | `4` | `PERM-086` |
| 约课设置 | `reservation.auto-join-lesson` | `true` | `PERM-086` |
| 约课设置 | `reservation.max-per-student-per-day` | `2` | `PERM-086` |
| 约课设置 | `reservation.remind-hours` | `24` | `PERM-086` |
| 约课设置 | `reservation.no-show-deduct` | `true` | `PERM-086` |
| 约课设置 | `reservation.under-capacity-policy` | `1` | `PERM-086` |
| 约课设置 | `reservation.under-capacity-check-hours` | `4` | `PERM-086` |
| 私教设置 | `tutoring.min-students` | `1` | `PERM-086` |
| 私教设置 | `tutoring.hold-hours` | `2` | `PERM-086` |
| 私教设置 | `tutoring.under-capacity-policy` | 空（继承租户值） | `PERM-086` |
| 工作台展示 | `dashboard.show-finance` | `edu_principal:all,edu_finance:all,edu_consultant:self` | **只读**（无写权限，`CONFIG_READONLY`） |

### 4.3 旧 `edu:config:update`（`PERM-076`）处置

| 项 | 处置 |
|---|---|
| 权限码与菜单行 `30255` | 保留，不删除（已授权的角色记录不回滚，删除会造成孤儿授权记录） |
| 写接口引用 | 从 `API-127` 移除；唯一保留引用是 `API-128`（租户开通初始化，需写 28 项配置） |
| 授予范围 | **不再授予 5 个预置业务角色**（`edu_principal` / `edu_consultant` / `edu_academic` / `edu_teacher` / `edu_finance`）；仅平台超管持有 |
| 读能力 | `API-126` / `API-129` 使用 `edu:config:query`（`PERM-021`），与本权限无关 |
| 角色矩阵可见行 | `02-permissions.md` 角色矩阵为 `edu:config:update` 追加一行「超管（仅初始化）」，避免「一行都没有」的现状继续 |

### 4.4 角色矩阵（本票新增行）

| 权限码 | 可见角色 |
|---|---|
| `edu:config:account:update` | 校长 / 财务 |
| `edu:config:sales:update` | 校长 / 顾问 |
| `edu:config:schedule:update` | 校长 / 教务 |
| `edu:config:order:update` | 校长 / 财务 |
| `edu:config:reservation:update` | 校长 / 教务 |
| `edu:config:update` | 超管（仅初始化，见 `§4.3`） |
| `dashboard.show-finance`（读） | 校长（通过 `edu:config:query` 读，写被拒 `CONFIG_READONLY`） |

### 4.5 前端按钮契约（供后续前端票，本票不实现）

| 页面 | 按钮 | 显示条件 |
|---|---|---|
| 教育设置 | 「扣课与账户」组保存 | `edu:config:account:update` |
| 教育设置 | 「线索与公有池」组保存 | `edu:config:sales:update` |
| 教育设置 | 「排课 / 班级容量 / 试听」组保存 | `edu:config:schedule:update` |
| 教育设置 | 「订单 / 退费」组保存 | `edu:config:order:update` |
| 教育设置 | 「约课 / 私教」组保存 | `edu:config:reservation:update` |
| 教育设置 | 「工作台展示」输入框 | 恒禁用（只读） |

前端不硬编码 5 个权限码的组归属：以 `API-126` 出参 `group` / `editable` 为准。

## 5. 状态机

### 5.1 班级学员（`TBL-08`）——新增「终态行复用」迁移

```mermaid
stateDiagram-v2
    [*] --> 在读: 入班 API-055（无行 INSERT）
    [*] --> 在读: 入班 API-055（软删行复活）
    [*] --> 在读: 入班 API-055（终态行重置）
    在读 --> 已转出: 转班 API-079（原班）
    在读 --> 已退班: 退班 API-056
    已退班 --> 在读: 再入班（复用原行）
    已转出 --> 在读: 再入班（复用原行）
```

| 迁移 | 触发 | 写入 |
|---|---|---|
| 无 → 在读 | `API-055` / `API-057` | `INSERT` 或 `UPDATE deleted = b'0', status = 1` 或 `UPDATE status = 1` |
| 在读 → 已转出 | `API-079` | `status = 2`、`quit_date = 当天` |
| 在读 → 已退班 | `API-056` | `status = 3`、`quit_date = 当天` |
| 已转出 / 已退班 → 在读 | `API-055` / `API-057` / `API-079` | `status = 1`、`join_date = 本次入班日`、`quit_date = NULL` |

终态（2 / 3）不再是「不可逆」——可逆但不新增行（`D-56`）。审计依赖操作日志，不在本表留多行历史。

### 5.2 课次与课次学员（`TBL-09` / `TBL-12` / `TBL-21`）

```mermaid
stateDiagram-v2
    [*] --> 待上课: 生成/手工新增
    待上课 --> 已上课: 点名（API-080/081）
    待上课 --> 已取消: API-067
    待上课 --> 已停课: 前端停课（D-48）
    已取消 --> 待上课: 不允许（重新建课次）
    已停课 --> 待上课: 不允许（重新建课次）
    已上课 --> 待上课: 撤销点名（API-083）
```

| 对象 | 迁移 | 写入 |
|---|---|---|
| 课次 | 待上课 → 已上课 | `status = 1`（点名后首次） |
| 课次 | 已上课 → 待上课 | 全部点名行撤销后 `status = 0` |
| 课次学员 | 0 未点名 → 1/2/3/4 | `status`、`check_time`、`operator_id`、`dec_lessons` |
| 课次学员 | 任意 → 0（撤销） | `status = 0`、`deducted = b'0'`、`dec_lessons = 0`、`check_time = NULL` |
| 扣课流水 | 有效（`status = 1`）→ 已撤销（`status = 2`） | `status = 2` **且** `active_lesson_student_id = NULL`；同时插一条 `type = 2 撤销` 的正数流水 |

**扣课与幂等**：`API-080` / `API-081` 先做条件更新 `UPDATE edu_lesson_student SET deducted = b'1', dec_lessons = ?, status = ? WHERE id = ? AND deducted = b'0'`，影响行数 = 1 才写流水；影响行数 = 0 → 说明已扣过 → `CONSUME_DUPLICATE` `1_003_010_003`。流水插入依赖 `uk_tenant_active_lesson_student_type` 兜底（`C-01`）。

### 5.3 课时账户与批次（`TBL-19` / `TBL-20`）

```mermaid
stateDiagram-v2
    [*] --> 有效: 收款开户
    有效 --> 已耗尽: 余额 = 0
    有效 --> 已过期: 批次全部过期
    有效 --> 冻结: API-115
    冻结 --> 有效: API-116
    有效 --> 已退: 退课（软删 deleted=1）
    已耗尽 --> 有效: 新批次入账
    已过期 --> 有效: 新批次入账
    已退 --> 有效: 重购同课（恢复原行）
```

| 迁移 | 触发 | 写入 |
|---|---|---|
| 无 → 有效 | `API-100` | `INSERT` 或恢复软删行 |
| 有效 ↔ 冻结 | `API-115` / `API-116` | `status = 5` / `status = 1` |
| 有效 → 已耗尽 | 扣课至 0 | `status = 2` |
| 已耗尽 / 已过期 → 有效 | 新批次 | `status = 1` |
| 有效 → 已退 | 退课 | `status = 4`、`deleted = b'1'` |
| 已退 → 有效 | 同键重购 | `deleted = b'0'`、`status = 1` |

`remaining_lessons` 恒等于有效批次 `remaining_lessons` 之和（`BR-16-09`），不由 `total - consumed` 反算。

### 5.4 约课（`TBL-27`）——取消不再是终态

```mermaid
stateDiagram-v2
    [*] --> 待确认: API-137（auto-join-lesson=true）
    [*] --> 待审核: API-137（auto-join-lesson=false）
    待审核 --> 已确认: API-138
    待审核 --> 已取消: API-139
    待确认 --> 已确认: 到课确认
    待确认 --> 已取消: API-139
    已确认 --> 已上课: 点名
    已确认 --> 爽约: 未到（no-show-deduct）
    已确认 --> 已取消: API-139
    已取消 --> 待确认: 再约同一目标（复用原行）
    已取消 --> 待审核: 再约同一目标（复用原行）
    已上课 --> [*]
    爽约 --> [*]
```

| 迁移 | 触发 | 写入 |
|---|---|---|
| 无 → 待确认 / 待审核 | `API-137` | `INSERT` |
| 待审核 → 已确认 | `API-138` | `status = 1`、`approve_time` |
| 0/1/5 → 已取消 | `API-139` | `status = 2`、`cancel_time` |
| 已取消 → 待确认 / 待审核 | `API-137` 复用 | `status = 0 或 5`、刷新日期时间与课程老师、`cancel_time = NULL`、`approve_time = NULL`、`lesson_id = 0` |
| 已确认 → 已上课 | 点名 | `status = 3` |
| 已确认 → 爽约 | 未到 | `status = 4` |

取消只释放座位（`reservedCount` 统计 `{0,1,5}`），不删除行；`已上课` / `爽约` 为终态，不复用（要再约同一目标先取消不可行 → 由 `RESERVATION_DUPLICATE` 拦住，这是有意的：同一课次上过就不能再约）。

**修正**：`已上课` / `爽约` 行仍占用唯一键，`API-137` 第 ⑤ 步对 `status ∈ {3,4}` 返回 `RESERVATION_DUPLICATE`（不是「复用」）。

### 5.5 作业（`TBL-30` / `TBL-31` / `TBL-32`）

```mermaid
stateDiagram-v2
    [*] --> 草稿: API-149
    草稿 --> 已发布: API-151（status=1）
    已发布 --> 草稿: API-151（status=0 撤回）
    已发布 --> 已截止: 读时兜底 / 定时任务（D-45）
    已截止 --> 已发布: 不允许（改截止时间需撤回，2 是终态）
```

| 对象 | 迁移 | 写入 |
|---|---|---|
| 作业 | 0 → 1 | `status = 1`、`publish_time = now`、按名单补齐记录行（不存在才插） |
| 作业 | 1 → 0 | `status = 0`、`publish_time = NULL` |
| 作业 | 1 → 2 | `status = 2`（`due_time < now`，读时兜底 + 每日 00:10 任务） |
| 作业记录 | 0 → 1 → 2 | `status`、`submit_time`、`score`、`remark` |
| 作业记录（名单变化） | 移出 → `deleted = b'1'`；再发布 → `deleted = b'0'` 且 `status = 0` | 唯一键去 `deleted` 后同键 1 行 |

`已截止` 是终态：要改内容必须先由定时任务之外的人工路径撤回——本票不改 `D-44` / `D-45` 的既有口径，只把唯一键改成「同键 1 行」。

### 5.6 状态与唯一键交互矩阵

| 唯一键 | 终态是否占用键 | 再建行为 |
|---|---|---|
| `uk_tenant_class_student` | 是（`status = 2/3`） | 复用终态行 |
| `uk_tenant_class_course` | 是（`deleted = b'1'`） | 复活 |
| `uk_tenant_lesson_student` | 是（`deleted = b'1'`） | 复活 |
| `uk_tenant_student_course_teacher` | 是（`deleted = b'1'` / `status = 4`） | 复活或重置 |
| `uk_tenant_biz_target_student` | 是（`status = 2`） | 复用；`status = 3/4` 拒绝 |
| `uk_tenant_date` | 是（`deleted = b'1'`） | 复活 |
| `uk_tenant_homework_target` / `uk_tenant_homework_student` | 是（`deleted = b'1'`） | 复活 |
| 其余 17 条 | 是（软删行占键） | 不复活，报冲突错误码 |

## 6. 配置项与默认值

### 6.1 平台级（`yudao.edu.*`，11 项，租户不可改）

| 配置键 | 默认值 | 说明 |
|---|---|---|
| `yudao.edu.enabled` | `true` | 教育模块总开关 |
| `yudao.edu.attendance-revoke-days` | `60` | 点名撤销窗口 |
| `yudao.edu.student-recycle-days` | `15` | 线索回收兜底天数 |
| `yudao.edu.export-max-rows` | `2000` | 导出上限（`EXPORT_ROWS_EXCEED`） |
| `yudao.edu.export-mask-sensitive` | `true` | 导出脱敏 |
| `yudao.edu.reconcile-batch-size` | `500` | 对账批次大小 |
| `yudao.edu.account-retry-times` | `3` | 扣课乐观锁重试次数 |
| `yudao.edu.tenant-expire-grace-days` | `7` | 到期只读宽限天数 |
| `yudao.edu.order-no-prefix` | `DD` | 订单号前缀 |
| `yudao.edu.payment-no-prefix` | `SK` | 收款单号前缀 |
| `yudao.edu.refund-no-prefix` | `TK` | 退费单号前缀 |

本票不改任何 `yudao.edu.*`；`application.yaml:361-380` 是唯一接线点（禁改区见 `§8`）。

### 6.2 租户级（28 项 / 10 组，含取值范围）

见 `§4.2`（默认值与权限点）与 `docs/modules/11-setting/prd.md` §10（取值范围）。本票**不新增配置项**，只把写权限按组拆开。

### 6.3 内置默认 N（5 项悬空继承的落地值）

| 列 | 0 的含义 | 内置默认值 N | 课程是否补列 |
|---|---|---|---|
| `edu_class.teach_lessons` | 继承 | `1.0` 课时 | 不补 |
| `edu_class.min_open_students` | 不限制（实值） | `0` | 不补 |
| `edu_class.leave_deduct_mode` | 不扣（实值） | `2` 的免扣比例 = `50%`（系统内置常量，不可配置，改这个数需要发版） | 不补 |
| `edu_class.absent_deduct` | 不扣（实值，`bit`） | `1` = 扣（默认值） | 不补 |
| `edu_class.capacity_overflow` | 不可超额（实值） | `0` = 不可超额（默认）/ `1` = 可超额且不设比例上限；班级级 opt-in | 不补 |

### 6.4 扣课时数六层优先级（唯一取值顺序）

| 层 | 来源列 | 作用时机 | 0 的含义 | 示例 |
|---|---|---|---|---|
| L1 | `edu_lesson_student.dec_lessons` | 点名时老师手填 | 未手填 → 取 L2 | 手填 1.0 → 实扣 1.0 |
| L2 | `edu_lesson.dec_count` | 生成课次时算出并落库 | 不适用（结果值恒 > 0） | 算得 1.5 → 点名默认 1.5 |
| L3 | `edu_schedule_plan.dec_lessons` | 生成课次 | 继承 → L4 | 计划 0.0、班课 1.5 → L4 |
| L4 | `edu_class_course.dec_lessons` | 生成课次 | 继承 → L5 | 班课 1.5 → 结果 1.5 |
| L5 | `edu_class.deduct_lessons` | 生成课次 | 继承 → L6 | 班级 2.0、班课 0.0 → L5 的 2.0 |
| L6 | `edu_course.dec_lessons` | 生成课次（终点） | 不允许为 0，为 0 则拒绝建课次 | 课程 1.0 → 结果 1.0 |

**两组标准输入的期望值（`AC-16-06`）**：

| 输入 | L3 | L4 | L5 | L6 | 结果 |
|---|---|---|---|---|---|
| 班级 2.0 + 该班该课程 1.5，计划 0 | 0.0 | 1.5 | 2.0 | 1.0 | **1.5**（L4 命中） |
| 课程 1.0 + 其余全 0 | 0.0 | 0.0 | 0.0 | 1.0 | **1.0**（L6 终点） |

**三个列名的保留理由（`D-58`）**：`dec_lessons` 同时存在于课程、班级、班级-课程、课次学员、计划五张表，是「配置值或结果值」的通用名；`deduct_lessons` 只存在于 `edu_class`，表达「班级扣减」；`dec_count` 只存在于 `edu_lesson`，表达「本次应扣」。改名会波及 6 层取值代码与全部 VO，收益为零，故全部保留，只补语义注释。

## 7. 非功能数字

### 7.1 数据量（单机构上限，承接 `cross/05-nfr.md`）

| 对象 | 上限 |
|---|---|
| 学员 | 10,000 |
| 班级 | 2,000 |
| 在读学员 | 5,000 |
| 课时账户 | 12,000 |
| 课消流水 | 2,000,000 |
| 点名记录 | 400,000 |
| 课次 | 30,000 |
| 订单 | 4,000 |
| 收款 | 5,000 |
| 平台租户 | 200 |

### 7.2 响应时间

| 指标 | 目标 | 来源 |
|---|---|---|
| 学员分页 | P95 ≤ 500ms / P99 ≤ 800ms（1 万学员） | `NFR-01` |
| 课消流水分页 | P95 ≤ 500ms（200 万条） | `NFR-02` |
| 批量点名 30 条 | P95 ≤ 1500ms | `NFR-03` |
| 收款 | P95 ≤ 800ms | `NFR-04` |
| 欠课时 | P95 ≤ 200ms（上限 300ms） | `NFR-05` |
| 今日冲突课次 | P95 ≤ 200ms | `NFR-06` |
| 班级列表 | P95 ≤ 500ms（课程集合一次 `IN`，不 N+1） | `NFR-09` |
| 入班 | ≤ 2 次查询，P95 ≤ 200ms | `NFR-10` |
| **恢复原行（单键）** | **≤ 3 次查询，P95 ≤ 300ms** | 本票新增（`D-55`） |
| **配置保存 28 项** | **P95 ≤ 400ms**（1 次批量校验 + 28 次 `UPDATE` 或 1 次 `CASE WHEN` 批量更新） | 本票新增 |
| **作业发布补齐记录（单班 ≤ 200 人）** | **P95 ≤ 800ms**（1 条 `INSERT ... SELECT`） | 本票新增 |
| 导出 2000 行 | P95 ≤ 3s，超限 `EXPORT_ROWS_EXCEED` `1_003_012_002` | `NFR-08` |

### 7.3 并发

| 编号 | 场景 | 目标 |
|---|---|---|
| `C-01` | 同一 `lesson_student_id` 20 并发扣课 | 只有 1 条有效流水 |
| `C-02` | 账户并发扣减 | 乐观锁重试 3 次，失败 `EDU_CONCURRENT_CONFLICT` `1_003_000_001` |
| `C-03` | 50 VU 混合读 10 分钟 | 错误率 < 0.1% |
| `C-04` | 跨租户访问 | 返回「不存在」，不泄露 |
| 本票新增 | 同键并发开户 / 约课 / 入班 / 节假日登记 | 表内 1 行；后到者拿到重复错误码，不产生 2 行 |

### 7.4 可用性与备份（不变）

| 指标 | 目标 |
|---|---|
| 月可用性 | ≥ 99.5%（`A-01`） |
| 备份 | 每日 02:00 全量，保留 7 天（`A-02`） |
| 恢复演练 | 抽查 25 表行数 + 账户余额恒等式（`A-03`） |
| 到期只读宽限 | 7 天（`A-04`） |

## 8. 禁止改动区

| 区域 | 具体路径 | 允许的动作 |
|---|---|---|
| 框架层 | `yudao-framework/**`（16 个子模块） | 零改动 |
| 依赖管理 | `yudao-dependencies/pom.xml`、根 `pom.xml` 的 `<dependencyManagement>` | 零改动；根 `pom.xml` `<modules>` 加 `yudao-module-edu` 一行属既有规划，**本票也不做** |
| 既有模块 | `yudao-module-system/**`、`yudao-module-infra/**` | 零改动 |
| 租户内核 | `TenantServiceImpl`、`TenantPackageServiceImpl`、`MenuServiceImpl` | 零改动（本票不碰开通初始化实现） |
| 既有库脚本 | `sql/mysql/ruoyi-vue-pro.sql`、`sql/mysql/quartz.sql` | 零改动 |
| 既有接口契约 | `/admin-api/system/**`、`/admin-api/infra/**`、`/system/auth/get-permission-info` 返回结构 | 零改动 |
| 既有 API 编号 | `API-001`–`API-154` 的路径与方法 | 只改校验/入参可空性/错误码集合，不改路径方法 |
| 既有错误码语义 | `cross/04-errors.md`（文件头标「72 条」；表体实为 73 行，差 1 行由实现票核对，不影响本设计） | 只新增 3 条（`1_003_006_014`、`1_003_010_005`、`1_003_012_004`），不改既有条目的码值与含义 |
| 本票禁改 | `src/`（`yudao-module-edu` 尚未创建亦不创建） | 零改动 |
| 表结构 | 32 张表的列**类型** | 只允许 `edu_schedule_plan.class_id` 与 `edu_lesson_student.consume_course_id` 两列的可空性变更，以及 `edu_course.total_lessons` 删列；其余列类型零改动 |

## 9. 设计决策（`D-53`–`D-65`）

- **`D-53` 空值与哨兵口径**：选了「`NULL` = 无关联；`0` 仅在是真实业务维度或未指定哨兵时保留，且 10 列逐列裁决」，不选「全库统一改 `NULL`」。理由：`edu_student_course.teacher_id`、`edu_reservation.target_id` 已进唯一键，改 `NULL` 会让同键多行 `NULL` 不冲突（`RISK-27` 直接落地），重复账户与重复约课会静默写入。
- **`D-54` 唯一键两分类**：选了「关联/明细行可恢复，主数据与单号不可恢复」，不选「24 条一律恢复原行」。理由：课程 `code`、订单号、批次号不表达「加入/退出」，复活旧主数据会把历史引用悄悄指向旧记录；而关联行（班级学员、班级课程、课次学员、账户、约课、作业对象/记录、节假日）本来就是同一关系的开关，只有 1 行才自洽。
- **`D-55` 恢复实现**：选了「`UPDATE` 原位复活 + 业务字段刷新 + 条件更新判影响行数」，不选「先 `DELETE` 再 `INSERT`」与「新增恢复接口」。理由：前者会在唯一键上自撞并丢历史，后者会为 8 个键新增 8 个接口，而「加入」的入口本来就存在；条件更新保证并发下只有一次成功。
- **`D-56` 终态行复用**：选了「班级学员 `status = 2/3` 与约课 `status = 2` 可重置回活跃态」，不选「终态即不可逆、要重开就新建行」。理由：唯一键不含 `status`，新建必然冲突；历史上「退班后再入班」是高频业务动作，必须支持。
- **`D-57` 悬空继承与措辞**：选了「5 项改为内置默认 / 实值口径，DDL 统一用『继承课程』与『内置默认』两套措辞」，不选「给 `edu_course` 补 5 列」。理由：补列会让课程维护成本翻倍，且机构实际按班配置（封版 I · A2）；两套措辞让 `AC-16-04` 的文件级 grep 可执行（`§0.3` 差异 2）。
- **`D-58` 扣课六层与列名**：选了「六层唯一优先级（L1 手填 > L2 课次 > L3 计划 > L4 班课 > L5 班级 > L6 课程）+ 三个列名全保留」，不选「改名统一为 `dec_lessons`」与「只保留 4 层」。理由：改名波及 6 层取值与全部 VO 且无收益；4 层无法解释「课次可人工调整」与「点名可手填实扣」两个既有能力（`FR-16-09`）。
- **`D-59` 冗余 `course_id` 三事件**：选了「历史不回写、新写强校验、查询按快照显示课程名」，不选「班级移除课程时级联清空历史课次 `course_id`」。理由：清空会让历史课消失去课程归属，对账无法按课程归集；快照口径与 `05-schedule`/`04-class` 现有描述一致（消除 `RISK-22`）。
- **`D-60` 配置写权限**：选了「单接口 `API-127` + 入口 5 选 1 + 服务内逐项按组校验 + 只读项拒绝 + 越权返回 HTTP 403 不新增业务码」，不选「拆 5 个接口」与「给越权单独定义业务码」。理由：拆接口会产生部分成功中间态；越权是权限问题，框架 403 语义已足够，`CONFIG_READONLY` 只用于「有写权限但该项只读」这一种情况。
- **`D-61` 死列 `total_lessons`**：选了「删除列并同步删 VO 字段」，不选「改可空 + 注释废弃」。理由：可空废弃列仍会被代码生成器映射进 DO/VO，实现阶段必然有人填它、读它；当前前端无教育域页面，删列零消费方。失败回退路径见 `M28`。
- **`D-62` 架构稿只登记增量**：选了「32 表全量清单 + 13 张变更表全字段 + 其余 19 张只登记键与索引」，不选「32 张表全部复制字段」。理由：复制既有 `design.md` 的表结构会造出第二真相，两处一旦漂移就是新的 `RISK-24`；未变更表的字段以 `docs/modules/<模块>/design.md` 为唯一真相。
- **`D-63` 可空列进索引**：选了「保留现有组合索引、不为 `NULL` 新增索引、可空列不进唯一键」，不选「为无班计划新增 `(tenant_id, status)` 索引」。理由：`class_id IS NULL` 可走现有最左前缀；`edu_lesson` 的日期查询已有 `idx_tenant_date_status` 覆盖，新增索引只增加写放大。
- **`D-64` 迁移注记形态**：选了「`M27`–`M29` 三段式 + 可重复执行 + 空表前提下仍写存量处理段」，不选「因表未建而省略存量段」。理由：`AC-16-09` 要求三段齐备；且 `M27` 的去重逻辑在「已建表环境」是唯一安全路径，写下来成本为零。
- **`D-65` 哨兵 `0` 逐列口径**：选了「2 列改 `NULL`（`edu_schedule_plan.class_id`、`edu_lesson_student.consume_course_id`），8 列保留 `0` 并逐列写明哨兵语义 / 是否参与唯一键 / 为何保留」，不选「按封版 `A1` 字面把 10 列全改 `NULL`」。理由：同封版的 `B1` 已明确保留 `0` 合法且给出三点写法；Jonny 2026-12-08 文档验收裁决已按 `B1` 定稿（PRD v2 §0 定稿表、§4.5、§11.6）。若按 `A1` 字面执行，`uk_tenant_biz_target_student` 与 `uk_tenant_student_course_teacher` 会放行多行 `NULL` 重复（`RISK-27` 落地），`edu_lesson_student.consume_teacher_id` / `edu_student_course.teacher_id` 的「班课共用账户」语义会与「无账户」混淆，且 `M27`–`M29` 与 `AC-16-02` 需整体重写（未采用理由见 `§1.4.2`）。

## 10. 风险（`RISK-22`–`RISK-30`）

| 编号 | 内容 | 门禁 / 处置 |
|---|---|---|
| `RISK-22` | 冗余列同步契约缺失，`05-schedule/design.md:184,193` 与 `04-class/design.md:223` 互相矛盾（与 `RISK-23` 一号一义，不混用） | `AC-16-15`；由 `D-59` 三事件表消除 |
| `RISK-23` | 哨兵 `0` 改 `NULL` 后业务层漏拦，静默重复落库（与 `RISK-22` 不混用） | `AC-16-03` / `AC-16-11`；由 `D-53` + `§2.12` 消除（本票改 `NULL` 的 2 列均不在任何唯一键内，保留 `0` 的 2 列在唯一键内且 `0` 参与唯一性判定）；另含 `CONSUME_COURSE_REQUIRED` 在当前库结构下不可达的防御性断言，见 `§2.6.1` |
| `RISK-24` | DDL 文本 / `design.md` / `prd.md` / `V*_seed.sql` 四处不同步，缺陷以新形式复发 | `AC-16-10` / `AC-16-14`；实现票逐文件对照 `§3.2` / `§4.1` |
| `RISK-25` | 权限拆分不彻底，仍留「配置写权限可改 `dashboard.show-finance`」的路径 | `AC-16-07`；`§4.2` 把它标为只读 + `CONFIG_READONLY` |
| `RISK-26` | 本票只改文档，开发仍按旧文档产出，清理成果不进代码 | `AC-16-13`；后续实现票的上下文文件清单必须引用改后文档 |
| `RISK-27` | 改 `NULL` 后唯一键放行重复行（多行 `NULL` 不冲突），重复账户 / 重复约课落库且无业务兜底 | `AC-16-03`；`D-53` 对已进唯一键的 2 列（`edu_student_course.teacher_id`、`edu_reservation.target_id`）保留 `0`，风险不落地 |
| `RISK-28` | `edu_lesson_consume.idx_tenant_batch_time` 引用不存在的 `batch_id` 列（`docs/modules/09-account/sql/ddl.sql:96`），按 DDL 建表直接失败；PRD 未覆盖 | 本票不修（超范围）；实现票删除该索引一行（最小化），补 `batch_id` 列另开票；建表验收前必须清零 |
| `RISK-29` | 终态行复用覆盖历史（约课取消时间、班级学员退班日期被下一次复用覆盖），审计链断裂 | 由操作日志承担审计；若审计要求升级，另开票引入 `edu_*_history` 表；本票在 `API-137` / `API-055` 明确「覆盖字段清单」 |
| `RISK-30` | `AC-16-04` 的文件级 grep 与保留覆盖语义的 2 列冲突，按 PRD 原文字面执行永远不通过 | 由 `D-57` 的两套措辞解决；实现票必须同步 `AC-16-04` 的说明文字（不改判定本身） |

## 11. 未决项

无。`§0.3` 的四处差异按「以实际 DDL 为准 + 回写 PRD 说明」处理；`§1.4` 的 `A1` / `B1` 口径关系已由 Jonny 2026-12-08 文档验收裁决定稿（`D-65`，2 列改 `NULL`、8 列保留 `0`）；免扣比例 50% 与 `capacity_overflow` 的语义也已定稿（`§3.2` TBL-07、`§6.3`）。本设计不存在待 Jonny 确认的条目，与 PRD v2 §11.6「本票无新增待确认项」一致。

## 12. 自查（本设计对 `AC-16-` 系列的可执行支撑）

| 需求 | 本设计的落点 | 自查命令 |
|---|---|---|
| `AC-16-01` 无班级一种写法 | `§2.3`、`TBL-10` | `grep -n "class_id" docs/modules/05-schedule/sql/ddl.sql`（实现后两行均不含 `DEFAULT 0`） |
| `AC-16-02` 10 列裁决表 | `§1.3`（主表 10 行，与 PRD §4.5 同序） | `grep -cE "^\| [0-9]+ \| \`edu_" docs/architecture/ALTA-25-cleanup/README.md`（值为 10） |
| `AC-16-03` 唯一键两表 + 接口 + 错误码 | `§2.12`（24 行，含接口与 `1_003_` 码） | `grep -c "uk_tenant_student_course_teacher\|uk_tenant_biz_target_student" docs/architecture/ALTA-25-cleanup/README.md`（≥ 6） |
| `AC-16-04` 5 列零命中「取课程」 | `D-57`、`TBL-07` | 实现后 `grep -rn "取课程" docs/modules/04-class/sql/ddl.sql` 无输出 |
| `AC-16-05` 仅 3 项覆盖课程 | `TBL-07` 末段 | `grep -c "覆盖课程" docs/modules/04-class/prd.md docs/modules/04-class/design.md`（合计 3） |
| `AC-16-06` 六层与两组输入 | `§6.4` | 表行数 = 6；两组示例结果 1.5 / 1.0 |
| `AC-16-07` 权限拆分 28/28 | `§4.1`、`§4.2` | 归属表行数 = 28；`edu:config:.*:update` ≥ 5；`show-finance` 标只读 |
| `AC-16-08` 唯一键 24 条 | `§3.3` | 表行数 = 24 |
| `AC-16-09` `M27` 起三段 | `§3.6` | 3 条注记 × 3 段 |
| `AC-16-11` 两轮闭环 | `§2.12.1`（8 个场景） | 每个场景「表内行数 = 1」 |
| `AC-16-12` `total_lessons` 处置 | `TBL-05`、`M28` | 实现后 `grep -n "total_lessons" docs/modules/03-course/sql/ddl.sql` 无输出 |
| `AC-16-13` 只改 `docs/` | 本文件 | `git diff --stat master-jdk25...HEAD` 全部以 `docs/` 开头 |
| `AC-16-15` 三事件 | `§2.4` | 三行事件表，各含历史 / 新数据 / 错误码 |
| `AC-16-17` 目录 slug 统一为 `ALTA-25-cleanup` | 本文件路径 | `test -f docs/architecture/ALTA-25-cleanup/README.md` 返回 0；`ls docs/requirements docs/architecture \| grep -E "^ALTA-" \| grep -vE "^ALTA-(21\|25)-"` 无输出 |
| `AC-16-18` `consume_course_id` 改 `NULL` + 新错误码 | `TBL-12.consume_course_id`、`§2.6.1`、`§2.15`、`API-080` / `API-081` | 本设计的落点（当次可验证）：`grep -c "CONSUME_COURSE_REQUIRED" docs/architecture/ALTA-25-cleanup/README.md` ≥ 1，`grep -n "consume_course_id" docs/modules/06-attendance/sql/ddl.sql` 现仍为 `NOT NULL DEFAULT 0`（DDL 文本改动属实现步 `M28`）。实现后验证：`grep -n "CONSUME_COURSE_REQUIRED" docs/requirements/ALTA-25-cleanup/README.md docs/modules/cross/04-errors.md` 两处均命中；DDL 该行不含 `NOT NULL DEFAULT 0` |
