# ALTA-25 解耦缺陷清理 · 需求文档（PRD）

- 票号：ALTA-25
- 状态：待 Jonny 签字（2026-12-08 文档验收二审修订版）
- 范围：`docs/modules/*/sql/ddl.sql`、各模块 `design.md` / `prd.md`、`docs/modules/cross/*` 登记表。**`src/` 零改动，不建表，不执行任何 SQL。**
- 依据：Jonny 2026-12-07 封版 I（A1–A5 / B1–B5 十条）+ 封版 II（唯一键与软删 / 唯一键全量边界 / RISK 编号拆分三条）+ 2026-12-08 文档验收裁决（三处定稿 + 必修 2 项）。票面正文仍是 v1，与上述裁决冲突处**以裁决为准**。
- 本版修订：① 目录 slug 改为 `docs/requirements/ALTA-25-cleanup/`，全库不再出现旧 slug；② `edu_lesson_student.consume_course_id` 改 `NULL` 口径并新增 `CONSUME_COURSE_REQUIRED` 错误码；③ 哨兵逐列口径按 `D-65` 定稿（2 列改 `NULL`、8 列保留 `0`）；④ 免扣比例 50% 明确为不可配置常量。

## 0. 一页结论（给 Jonny）

32 张表的说明书里有 5 类「单看能跑、凑一起就打架」的地方。现在改文档半天；等代码生成器跑完再改，就要改表 + 迁数据 + 改代码。

本票只做一件事：**把说明书改到自洽**。改完的判定标准是——开发按文档建表、写代码、跑验收时，不会再遇到「文档说要取课程、课程上没这列」「两个地方对同一个意思写两种默认值」「唯一键拦不住重复、或者拦死了重建」这类事。

你已经在封版 I / II 与 2026-12-08 文档验收裁决里把口径定死了，本 PRD 把它们落成可验收的条目，不再问你同一件事。以下三条**已定稿，不再讨论**：

| 事项 | 定稿口径 |
|---|---|
| `leave_deduct_mode = 2`（部分免扣）的免扣比例 | **50%，系统内置常量，不可配置**；改这个数需要发版 |
| `capacity_overflow` | **0 = 不可超额（默认）；1 = 可超额且不设比例上限**；班级级 opt-in，全局默认不可超额 |
| 哨兵 `0` 逐列口径 | **只 2 列改 `NULL`**（`edu_schedule_plan.class_id`、`edu_lesson_student.consume_course_id`），**其余 8 列保留 `0`** 并逐列写明语义；`D-65` 按此定稿 |

## 1. 本票在解决谁的什么问题

**直接用户**：接后续实现票的开发工程师与执行 agent。他们按 `docs/modules/*/sql/ddl.sql` 建表、按 `design.md` 写逻辑、按 `06-acceptance.md` 跑验收。文档里任何一处自相矛盾，都会在实现阶段变成一次返工或一个线上事故。

**间接受影响**：教务与财务。扣课时数口径错 → 扣错课时、家长投诉；唯一键口径错 → 重复账户、重复约课落库、对账对不平；配置写权限错 → 财务数据给错人看。

**为什么现在做**：代码生成器尚未跑，表尚未建。此刻改文档成本是几小时；建表后改，要写迁移、迁数据、验证回滚。

## 2. 模块一 · 05 排课与课次

### 2.1 业务说明

教务在排课页把「班级 + 星期时段 + 课程」排成一学期的课次。私教课不进班级，直接挂课次学员。课次是扣课的源头：一次课次扣多少课时，由课程、班级、班级-课程、计划、课次五处参数逐层决定。本模块要修三件事：「无班级」现在有两种写法、课次的 `course_id` 是冗余列却没有同步规则、扣课数在计划与课次两级上「0」和「1.0」含义冲突。

### 2.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-01 统一「无班级」空值表达 | 教务 | 已登录，租户未到期 | `edu_lesson.class_id` 与 `edu_schedule_plan.class_id` 的 DEFAULT 与 COMMENT 统一为 `NULL` 口径，语义「为空 = 私教课 / 无班计划」；`D-53` 记录该口径 | 私教课次 `class_id` 为空时不做班级课程校验；按 `class_id` 过滤的查询改为 `IS NULL` 判定 | `edu:schedule:query` |
| FR-16-07 冗余 `course_id` 同步契约 | 教务 | 班级已挂课程 | 三个事件各有成文规则：① 班级移除课程 ② 课程删除 ③ 课次改课。每个事件写明「历史数据怎么办 / 新数据怎么拦 / 报什么错」 | 历史课次 `course_id` 变成「当时合法、现在非法」时不回写、不删除，查询按快照口径；新写入一律强校验 | `edu:class:update`、`edu:schedule:update` |
| FR-16-08 扣课时数优先级表 | 教务、财务 | 课程、班级、计划均已配置 | 六层取值按唯一优先级表判定，生成课次时算出 `dec_count` 写入 | 任一层为 0 表示继承下一层；最底层课程 `dec_lessons` 是终点，不可为 0 | `edu:schedule:update` |
| FR-16-09 扣课时数列名裁决 | 开发 | — | 三个列名 `dec_lessons` / `deduct_lessons` / `dec_count` 各写一句「为什么保留」，不再新增同义列 | 不改列名（改名会波及 6 层与全部接口 VO），只补语义说明 | — |

### 2.3 字段清单（本票触及的字段）

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_lesson.class_id` | bigint | 否 | `NULL` 或班级 id | 班级编号；为空 = 私教课或临时课。**本票统一为 NULL 口径** | 机构 |
| `edu_schedule_plan.class_id` | bigint | 是 | `NULL` 或班级 id | 班级编号；为空 = 私教/无班计划。**本票由 `NOT NULL DEFAULT 0` 改为可空** | 机构 |
| `edu_lesson.course_id` | bigint | 是 | 课程 id | 课程编号（冗余）。写入时必须在班级课程集合内；历史值不回写 | 机构 |
| `edu_lesson.dec_count` | decimal(4,1) | 是 | 0.1–99.9 | 本次应扣课时数。生成时按优先级表算出并写入，落库值恒为正数 | 机构 |
| `edu_schedule_plan.dec_lessons` | decimal(4,1) | 是 | 0.0–99.9 | 每次扣课时数；**0 = 继承下一层**（本票默认值由 `1.0` 改为 `0.0`） | 机构 |

### 2.4 流程图

```mermaid
flowchart TD
    A["教务新建课次"] --> B{"class_id 是否为空"}
    B -- "为空（私教/临时课）" --> C["跳过班级课程校验"]
    B -- "非空（班级课）" --> D{"course_id 属于该班 edu_class_course"}
    D -- "是" --> E["落库"]
    D -- "否" --> F["CLASS_COURSE_NOT_EXISTS 1_003_005_006<br/>不落库"]
    C --> G["按优先级表计算 dec_count"]
    E --> G
    G --> H["写入 edu_lesson.dec_count（正数）"]
```

## 3. 模块二 · 04 班级与分班

### 3.1 业务说明

教务建班时填 8 项教学参数，其中多项写「0 = 取课程默认值」。问题是：课程表上根本没有这些列，覆盖逻辑无从实现。本模块要把这 5 项改成「0 = 系统内置默认 N」并写明 N，同时把「班级覆盖课程」收窄到课程上真实存在的字段。

### 3.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-05 5 项悬空继承改内置默认 | 教务 | 已登录 | `teach_lessons` / `min_open_students` / `leave_deduct_mode` / `absent_deduct` / `capacity_overflow` 五列 COMMENT 由「0 = 取课程」改为「0 = 系统内置默认 N」并写明 N；`edu_course` 不补列 | 课程级不可配这 5 项；改配置只影响之后新建的班级 | `edu:class:update` |
| FR-16-06 班级教学参数口径收窄 | 教务 | 班级已存在 | 8 项中仅 3 项保留「覆盖课程」语义：`deduct_lessons`→`edu_course.dec_lessons`、`lesson_minutes`→`edu_course.lesson_minutes`、`allow_online_select`（班级自足，不涉及课程）；其余 5 项按内置默认 | `FR-04-09` 与 `04-class/design.md` 同步改写，不再出现「8 项全部覆盖课程」 | `edu:class:update` |
| FR-16-04 唯一键软删口径统一 | 开发 | — | 全库唯一键只含业务列、不含 `deleted`；软删后重新加入 = `UPDATE ... SET deleted = 0` 恢复原行，不新增行 | 恢复时该键已有活行 → 报业务错误码；并发恢复必须幂等 | — |

### 3.3 字段清单

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_class.deduct_lessons` | decimal(4,1) | 是 | 0.0–99.9 | 每次扣减课时；0 = 取课程 `dec_lessons`。**保留覆盖语义** | 机构 |
| `edu_class.teach_lessons` | decimal(4,1) | 是 | 0.0–99.9 | 每次授课课时（课酬结算口径）；**0 = 内置默认 1.0** | 机构 |
| `edu_class.lesson_minutes` | int | 是 | 30–300 | 单次上课时长；0 = 取课程 `lesson_minutes`。**保留覆盖语义** | 机构 |
| `edu_class.min_open_students` | int | 是 | 0–500 | 开课人数下限；**0 = 内置默认 0（不限制）** | 机构 |
| `edu_class.leave_deduct_mode` | tinyint | 是 | 0/1/2 | 请假扣课：0 不扣 1 扣 2 部分免扣；**2 的免扣比例 = 系统内置常量 50%，不可配置，改这个数需要发版** | 机构 |
| `edu_class.absent_deduct` | bit(1) | 是 | b'0'/b'1' | 未到是否扣课时；**1 = 内置默认扣（D-05）** | 机构 |
| `edu_class.capacity_overflow` | tinyint | 是 | 0/1 | 超额限制；**0 = 不可超额（默认），1 = 可超额且不设比例上限**；班级级 opt-in，全局默认不可超额 | 机构 |
| `edu_class.allow_online_select` | bit(1) | 是 | b'0'/b'1' | 该班是否允许被约/被选（D-33）。班级自足，不涉及课程 | 机构 |
| `edu_class_course.dec_lessons` | decimal(4,1) | 是 | 0.0–99.9 | 该班该课程每次扣课数；0 = 继承下一层。**优先级最高的一层配置** | 机构 |
| `edu_class_course` 唯一键 | — | — | — | `uk_tenant_class_course (tenant_id, class_id, course_id)`，**本票确认不含 `deleted`** | 机构 |

### 3.4 流程图

```mermaid
sequenceDiagram
    participant J as 教务
    participant C as 04 班级
    participant S as 05 排课
    J->>C: 从班级移除一门课程
    C->>C: 删除 edu_class_course 行
    C-->>S: 历史课次与课消不回写、不删除
    Note over C,S: 该班后续不能再排这门课；<br/>已存在的课次 course_id 保留为历史快照
    J->>S: 新建该班课次（course_id = 已移除的课）
    S-->>J: CLASS_COURSE_NOT_EXISTS 1_003_005_006，不落库
```

## 4. 模块三 · 06 点名与课消

### 4.1 业务说明

老师点名后，系统按课次应扣数写实扣，并从学员的课时账户里扣。本模块要修两件事：`consume_course_id` 现在用 `0` 表示「还没定」，等于留了一条静默写入 `0` 的路径——既然点名时必须知道扣哪门课，这一列就该用 `NULL` 表示「尚未确定」；实扣数 `dec_lessons` 在优先级链上是最后一层，需要明确它是「结果值」而不是「配置值」。

### 4.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-02 10 处哨兵 `0` 逐列裁决 | 开发 | — | 对 10 列逐列给出「改 `NULL`」或「保留 `0` 并写明 `0` 的语义」；裁决写入 `D-65`，逐列表见 §4.5 | 改 `NULL` 的列必须同步唯一键等价性说明；未列入的同类列不计入统计 | — |
| FR-16-08 扣课时数优先级表 | 教务 | 课次已生成 | 点名时按优先级表算出实扣，写入 `edu_lesson_student.dec_lessons` | 请假/补课不扣（D-05）；余额不足按 `attendance.allow-negative` 决定是否扣成负数 | `edu:attendance:update` |

### 4.3 字段清单

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_lesson_student.consume_course_id` | bigint | 否 | `NULL` 或课程 id | 实际消费课程，扣课账户由此决定。**定稿：`NULL DEFAULT NULL`，`NULL` = 尚未确定消费课程**。点名成功时必须写真实 `course_id`；写入前为空则拒绝点名并返回 `CONSUME_COURSE_REQUIRED` `1_003_006_014`。该列不在任何唯一键内，改 `NULL` 不引发重复放行 | 机构 |
| `edu_lesson_student.consume_teacher_id` | bigint | 是 | 老师 id 或 `0` | 实际消费老师；**保留 `0`，`0` = 班课共用账户，是合法业务值（D-16）** | 机构 |
| `edu_lesson_student.dec_lessons` | decimal(4,1) | 是 | 0.0–99.9 | 实扣课时数。**结果值**，由点名按优先级表算出后写入，不参与配置继承 | 机构 |
| `edu_lesson_student.class_id` | bigint | 否 | `NULL` 或班级 id | 班级编号；为空 = 补课/调课生。**已是 NULL 口径，本票不改** | 机构 |

### 4.5 哨兵 `0` 十列逐列裁决表（`D-65`）

| # | 列名 | 文件:行 | 现状 | 裁决 | 语义 / 理由 |
|---|---|---|---|---|---|
| 1 | `edu_class_student.consume_course_id` | `04-class/sql/ddl.sql:36` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 未指定默认消费课程；点名时按「课次学员 `consume_course_id` → 本列 → 课次 `course_id`」三级解析 |
| 2 | `edu_schedule_plan.class_id` | `05-schedule/sql/ddl.sql:43` | `NOT NULL DEFAULT 0` | **改 `NULL`** | `NULL` = 私教 / 无班计划；与 `edu_lesson.class_id` 口径一致 |
| 3 | `edu_lesson_student.consume_course_id` | `06-attendance/sql/ddl.sql:11` | `NOT NULL DEFAULT 0` | **改 `NULL`** | `NULL` = 尚未确定消费课程；点名成功时必须写真实 `course_id`，否则 `CONSUME_COURSE_REQUIRED` `1_003_006_014` |
| 4 | `edu_lesson_student.consume_teacher_id` | `06-attendance/sql/ddl.sql:12` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 班课共用账户，是真实业务维度（D-16），不是「无关联」 |
| 5 | `edu_student_course.teacher_id` | `09-account/sql/ddl.sql:10` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 班课共用账户；进唯一键 `uk_tenant_student_course_teacher`，`0` 参与唯一性判定 |
| 6 | `edu_reservation.target_id` | `14-reservation/sql/ddl.sql:9` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 未指定约课目标；落库前必填真实目标；进唯一键 `uk_tenant_biz_target_student`，`0` 参与唯一性判定 |
| 7 | `edu_reservation.course_id` | `14-reservation/sql/ddl.sql:11` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 未确定课程；班级约课取该班课程，私教取所购课程 |
| 8 | `edu_reservation.teacher_id` | `14-reservation/sql/ddl.sql:12` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 班级约课，上课老师取课次老师 |
| 9 | `edu_reservation.lesson_id` | `14-reservation/sql/ddl.sql:18` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 尚未成课；成课后回填课次 id |
| 10 | `edu_reservation.operator_id` | `14-reservation/sql/ddl.sql:21` | `NOT NULL DEFAULT 0` | 保留 `0` | `0` = 系统自动生成（非人工操作） |

合计：**2 列改 `NULL`（#2、#3），8 列保留 `0`**。与封版 I `A1` 字面口径（10 列全改 `NULL`）的关系：`A1` 的落地形态由同封版的 `B1` 给出——保留 `0` 时写明「哨兵值 / 是否参与唯一键 / 为何保留」，逐列落笔即满足 `B1`；`D-65` 按本表定稿。

### 4.4 流程图

```mermaid
flowchart TD
    A["老师点名：出勤 / 缺勤 / 请假 / 补课"] --> B{"状态"}
    B -- "出勤" --> C["扣"]
    B -- "缺勤" --> C
    B -- "请假 / 补课" --> D["不扣（D-05）"]
    C --> E["读课次 dec_count"]
    E --> F["写入 dec_lessons = dec_count"]
    F --> G{"账户余额是否足够"}
    G -- "足够" --> H["按批次顺序扣减"]
    G -- "不足" --> I{"attendance.allow-negative"}
    I -- "true" --> H
    I -- "false" --> J["ACCOUNT_INSUFFICIENT 1_003_010_001"]
```

## 5. 模块四 · 09 课时账户

### 5.1 业务说明

学员每买一门课、每换一个老师，就有一个课时账户。账户的唯一键是「学员 + 课程 + 老师」，其中「老师 = 0」表示班课共用账户。这个 `0` 现在同时承担「无老师」和「班课老师」两种含义，又被写进了唯一键。本模块要定：`0` 到底怎么裁、改 `NULL` 之后唯一键还拦不拦重复、软删后重建同一账户是新建一行还是恢复原行。

### 5.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-02 哨兵 `0` 逐列裁决 | 开发 | — | `edu_student_course.teacher_id` 裁决为「保留 `0`」：`0` = 班课共用账户，是真实业务维度，不是「无关联」 | 若裁决为改 `NULL`，必须写明唯一键如何继续拦重复 | — |
| FR-16-03 唯一键与重复校验契约 | 开发 | — | 每个受影响唯一键写两张表：「允许出现的重复行」vs「必须禁止的重复行」；再写「同一业务记录连续删除两次并重建」的预期 | 业务层前置校验必须落到具体接口 + 具体错误码，不接受「由业务层校验」这种写法 | — |
| FR-16-04 唯一键软删口径 | 开发 | — | `uk_tenant_student_course_teacher` 不含 `deleted`；账户退掉后再买同一门课 = 恢复原行 | 恢复时该键已有活行 → `ACCOUNT_DUPLICATE`；并发恢复幂等 | `edu:account:adjust` |

### 5.3 字段清单

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_student_course.teacher_id` | bigint | 是 | 老师 id 或 `0` | 授课老师；**0 = 班课共用账户，私教按老师各自建账（D-16）。保留 0** | 机构 |
| `edu_student_course.student_id` | bigint | 是 | 学员 id | 学员编号 | 机构 |
| `edu_student_course.course_id` | bigint | 是 | 课程 id | 课程编号 | 机构 |
| `edu_student_course.remaining_lessons` | decimal(8,1) | 是 | ≥ 0 或负数 | 各有效批次剩余之和；负数表示欠课时（`FR-09-08`） | 机构 |
| `edu_student_course.version` | int | 是 | ≥ 0 | 乐观锁版本（D-08） | 机构 |

### 5.4 流程图

```mermaid
sequenceDiagram
    participant J as 教务
    participant A as 09 账户
    J->>A: 学员退课（软删账户行）
    A->>A: deleted = 1
    Note over A: 唯一键不含 deleted，<br/>该行仍占用 (租户,学员,课程,老师) 这个键
    J->>A: 同一学员重新购买同一门课
    A->>A: 查到该键已有软删行
    A->>A: UPDATE ... SET deleted = 0 恢复原行
    Note over A: 不新增行；表内该键始终只有 1 行
    J->>A: 再次退课
    A-->>J: 成功，deleted = 1，不报唯一键冲突
```

## 6. 模块五 · 14 约课

### 6.1 业务说明

家长或顾问给学员约课，约课记录要指向「约的是什么」（班级课次或私教时段）。这个指向字段 `target_id` 和另外 4 个关联字段都用 `0` 表示「无」，其中 `target_id` 已经进了唯一键。本模块要定：这些 `0` 怎么裁、改 `NULL` 之后「同一学员对同一课次重复约课」还拦不拦得住。

### 6.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-02 哨兵 `0` 逐列裁决 | 开发 | — | `target_id` / `course_id` / `teacher_id` / `lesson_id` / `operator_id` 五列逐列裁决 | 未列入本票的同类列不计入统计 | — |
| FR-16-03 唯一键与重复校验契约 | 开发 | — | `uk_tenant_biz_target_student` 写明：同一学员对同一目标只允许一条有效约课；重复约课由 `API-137` 前置校验返回 `RESERVATION_DUPLICATE` 1_003_014_003 | 取消后重新约同一课次必须成功（不是重复） | `edu:reservation:update` |

### 6.3 字段清单

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_reservation.biz_type` | tinyint | 是 | 1/2 | 1 班级约课 2 私教约课（D-34） | 机构 |
| `edu_reservation.target_id` | bigint | 是 | 课次 id 或时段 id | 约课目标（D-35）。**裁决：保留 `0`，`0` 不是合法目标 id，落库前必须填真实目标** | 机构 |
| `edu_reservation.course_id` | bigint | 是 | 课程 id 或 `0` | 班级约课取该班课程，私教取所购课程；**保留 `0` = 未确定课程** | 机构 |
| `edu_reservation.teacher_id` | bigint | 是 | 老师 id 或 `0` | 私教必填；**保留 `0` = 班级约课取课次老师** | 机构 |
| `edu_reservation.lesson_id` | bigint | 是 | 课次 id 或 `0` | 成课后生成的课次；**保留 `0` = 尚未成课** | 机构 |
| `edu_reservation.operator_id` | bigint | 是 | 员工/家长/学员 id 或 `0` | 操作人；**保留 `0` = 系统自动生成** | 机构 |
| `edu_reservation.status` | tinyint | 是 | 0–5 | 0 待确认 1 已确认 2 已取消 3 已上课 4 爽约 5 待审核 | 机构 |

### 6.4 流程图

```mermaid
flowchart TD
    A["顾问代学员约课 API-137"] --> B{"biz_type"}
    B -- "1 班级约课" --> C{"课次开放约课且未满员"}
    B -- "2 私教约课" --> D{"时段可用"}
    C -- "否" --> E["RESERVATION_NOT_OPEN 1_003_014_006<br/>或 RESERVATION_FULL 1_003_014_002"]
    D -- "否" --> F["TEACHER_AVAILABLE_NOT_EXISTS 1_003_014_005"]
    C -- "是" --> G{"该学员对该目标已有有效约课"}
    D -- "是" --> G
    G -- "有" --> H["RESERVATION_DUPLICATE 1_003_014_003"]
    G -- "无" --> I["落库"]
    I --> J{"reservation.auto-join-lesson"}
    J -- "true" --> K["直接确认并写课次学员行"]
    J -- "false" --> L["status = 5 待审核"]
```

## 7. 模块六 · 11 机构设置

### 7.1 业务说明

校长在「教育设置」页改 28 项配置，保存即生效。现在这 28 项只由一个权限点 `edu:config:update` 控制，而这个权限在角色矩阵里一行都没有——等于「谁拿到它，谁就能改全部 28 项」，其中 `dashboard.show-finance` 的值直接写着「哪些角色能看到财务卡片」，拿到写权限就能给自己开财务数据。本模块要把写权限按业务组拆开，并把这一项单独摘出来。

### 7.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-10 配置写权限按组拆分 | 校长、教务、财务、顾问 | 已登录 | 一个写权限拆成 5 个，按业务组归属；28 项逐项落到某个新权限点，无遗漏；旧 `edu:config:update` 保留但降为只读别名，不再授予任何角色 | 每个新权限点在角色矩阵必须有可见角色行；28 项归属表逐项列名 | 见 7.3 |
| FR-16-11 `dashboard.show-finance` 只读化 | 校长 | — | 该项移出所有配置写权限的可写范围，标为只读；「角色-数据范围」正式授权模型另开票 | 任何配置写权限都不得扩大数据可见范围 | `edu:config:query` |

### 7.3 字段清单与权限拆分表

| 新权限点 | 覆盖配置组 | 项数 | 可见角色 |
|---|---|---|---|
| `edu:config:account:update` | 扣课与账户 | 4 | 校长、财务 |
| `edu:config:sales:update` | 线索与公有池 | 2 | 校长、顾问 |
| `edu:config:schedule:update` | 排课与冲突 / 班级容量 / 试听提醒 | 4 | 校长、教务 |
| `edu:config:order:update` | 订单与收款 / 退费 | 6 | 校长、财务 |
| `edu:config:reservation:update` | 约课设置 / 私教设置 | 11 | 校长、教务 |
| 只读（无写权限） | 工作台展示 | 1 | 校长（读） |

合计 4+2+4+6+11+1 = 28 项，10 组，无遗漏。

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_tenant_config.config_key` | varchar(100) | 是 | 28 个已登记键 | 配置键；不在白名单的键不可写（`CONFIG_KEY_NOT_EXISTS`） | 机构 |
| `edu_tenant_config.config_group` | varchar(50) | 是 | 机构设置 / 系统设置 | 配置分组 | 机构 |
| `edu_tenant_config.value` | varchar(500) | 是 | 按项定义 | 配置值。`dashboard.show-finance` 本票起只读 | 机构 |

### 7.4 流程图

```mermaid
flowchart TD
    A["用户打开教育设置页"] --> B{"持有哪个配置写权限"}
    B -- "无任何写权限" --> C["全部只读"]
    B -- "edu:config:account:update" --> D["仅「扣课与账户」组可写"]
    B -- "edu:config:order:update" --> E["仅「订单与收款 / 退费」组可写"]
    B -- "edu:config:reservation:update" --> F["仅「约课 / 私教」组可写"]
    B -- "edu:config:schedule:update" --> G["仅「排课 / 班级容量 / 试听」组可写"]
    D --> H{"尝试修改 dashboard.show-finance"}
    E --> H
    F --> H
    G --> H
    H -- "是" --> I["拒绝：该项只读，不在任何写权限范围"]
    H -- "否" --> J["保存并生效"]
```

## 8. 模块七 · 15 课后作业

### 8.1 业务说明

老师布置作业时可指定对象（班级或学员），作业与班级解耦（D-52）。本模块只涉及一处口径统一：作业的两张表唯一键含 `deleted`，而全库其余唯一键都不含。本票把这两条对齐到「不含 `deleted`」，并补上软删后重新布置的恢复规则。

### 8.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-04 唯一键软删口径统一 | 开发 | — | `uk_tenant_homework_student` 与 `uk_tenant_homework_target` 去掉 `deleted` 列；同一学员重复加入同一作业 = 恢复原行 | 同一作业对同一对象重复布置 → `EDU_IDEMPOTENT_REPEAT`；取消布置后再布置 → 恢复原行成功 | `edu:homework:publish` |

### 8.3 字段清单

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_homework_target.target_type` | tinyint | 是 | 1/2 | 1 班级 2 学员 | 机构 |
| `edu_homework_target.target_id` | bigint | 是 | 班级 id 或学员 id | 布置对象编号 | 机构 |
| `edu_homework_student.student_id` | bigint | 是 | 学员 id | 应交学员 | 机构 |
| `deleted` | bit(1) | 是 | b'0'/b'1' | 软删标记。**本票起不再进唯一键** | 机构 |

### 8.4 流程图

```mermaid
flowchart TD
    A["老师布置作业给某班"] --> B{"该作业对该班是否已有行"}
    B -- "无" --> C["新增 edu_homework_target"]
    B -- "有且 deleted = 0" --> D["EDU_IDEMPOTENT_REPEAT 1_003_000_002"]
    B -- "有且 deleted = 1" --> E["UPDATE deleted = 0 恢复原行"]
    C --> F["按班级名单生成应交学员行"]
    E --> F
```

## 9. 模块八 · 03 课程与收费

### 9.1 业务说明

课程是扣课时数的终点层。本模块要处理一处死列：`total_lessons` 的注释自己写着「历史字段，扣课以课次 `dec_count` 为准」，但它仍然 `NOT NULL`，实现时必然有人去填它、读它。本票把它明确处理掉。

### 9.2 功能清单

| 功能 | 使用角色 | 前置条件 | 主流程 | 异常与边界 | 权限点 |
|---|---|---|---|---|---|
| FR-16-12 死列 `total_lessons` 处置 | 开发 | — | 删除该列；若保留则改为可空并标「废弃，不参与任何计算」 | 不因删列改动任何接口 VO 的既有字段语义 | `edu:course:update` |
| FR-16-08 扣课时数优先级表 | 教务 | 课程已建 | `edu_course.dec_lessons` 是优先级链的终点层，不可为 0 | 课程未配置扣课数 → 建课次时拒绝，不静默取 0 | `edu:course:update` |

### 9.3 字段清单

| 字段名 | 类型 | 必填 | 取值范围 | 说明 | 归属 |
|---|---|---|---|---|---|
| `edu_course.total_lessons` | decimal(6,1) | 是 | — | 标准总课时。**本票处置：删除，或改可空 + 注释「废弃」** | 机构 |
| `edu_course.dec_lessons` | decimal(4,1) | 是 | 0.1–99.9 | 默认每次扣课时数。**优先级链终点，不可为 0** | 机构 |
| `edu_course.lesson_minutes` | int | 是 | 30–300 | 单次课时长（分钟）。班级 `lesson_minutes = 0` 时取此值 | 机构 |
| `edu_course.max_students` | int | 是 | 1/2/3 或 `0` | 私教人数上限；0 = 按班级容量 | 机构 |

### 9.4 流程图

```mermaid
flowchart TD
    A["生成课次：需要 dec_count"] --> B{"计划 dec_lessons 非 0"}
    B -- "是" --> C["取计划值"]
    B -- "否" --> D{"班级-课程 dec_lessons 非 0"}
    D -- "是" --> E["取班级-课程值"]
    D -- "否" --> F{"班级 deduct_lessons 非 0"}
    F -- "是" --> G["取班级值"]
    F -- "否" --> H{"课程 dec_lessons 非 0"}
    H -- "是" --> I["取课程值（终点）"]
    H -- "否" --> J["拒绝建课次：课程未配置扣课数"]
    C --> K["写入 edu_lesson.dec_count"]
    E --> K
    G --> K
    I --> K
```

## 10. 与参考系统的差异

参考系统指调研阶段的对照系统（`xue.yunvip123.com`）。本票是内部一致性清理，不引入新业务形态，因此差异项集中在「数据模型怎么表达」上。

| 项 | 参考系统 | 我们的口径 | 判定 | 理由 |
|---|---|---|---|---|
| 私教是否建班 | 一对一课程自动建一对一班级 | 私教不进班级，课次 `class_id` 为空 | 不做 | 临时课、代课、合班频繁，建班会让班级列表被 1 人班污染（D-22 / D-27） |
| 扣课口径 | 按课程总课时扣 | 按课次 `dec_count` 扣，六层优先级取值 | 简化 | 同课程不同课次时长与工作量不同（D-25 / D-26） |
| 课程级可配参数 | 课程上配置完整教学参数 | 课程只保留 `dec_lessons` / `lesson_minutes` / `max_students`；其余 5 项课程级不可配 | 简化 | 5 项在课程上无列，且机构实际按班配置；补列会让课程维护成本翻倍（封版 I · A2） |
| 「无关联」的表达 | 未做专项核对 | 统一为 `NULL`；确属业务维度的 `0` 保留并写明语义 | 简化 | 两种写法并存会让每个查询都要判 `IS NULL OR = 0` |
| 唯一键与软删 | 未做专项核对 | 唯一键只含业务列，软删后恢复原行 | 简化 | 含 `deleted` 会让同键多行堆积，统计与对账要额外去重（封版 II · 1） |
| 配置写权限粒度 | 未做专项核对 | 按 5 个业务组拆分，财务可见范围单独只读 | 简化 | 单权限管 28 项会让写权限持有者自我扩权（封版 I · A4） |
| 表结构整体 | 完整业务表 | 32 张表，本票不新增不删除 | 不做 | 本票只改文档与 DDL 文本，表数固定 |

> 「未做专项核对」的三项，本轮调研没有产出对应的对照结论。本 PRD 不据此推断参考系统的实现，也不照搬。

## 11. 编号总表

### 11.1 功能需求与验收标准

| FR | 内容 | 挂的 AC |
|---|---|---|
| FR-16-01 | 统一「无班级」空值表达为 `NULL` | AC-16-01 |
| FR-16-02 | 10 处哨兵 `0` 逐列裁决（2 列改 `NULL`、8 列保留 `0`，`D-65`） | AC-16-02、AC-16-18 |
| FR-16-03 | 唯一键与重复校验契约（两表 + 恢复预期） | AC-16-03、AC-16-11 |
| FR-16-04 | 唯一键软删口径统一为「不含 `deleted` + 恢复原行」 | AC-16-08、AC-16-11 |
| FR-16-05 | 5 项悬空继承改「0 = 系统内置默认 N」 | AC-16-04 |
| FR-16-06 | 班级教学参数口径收窄为 3 项覆盖课程 | AC-16-05 |
| FR-16-07 | 冗余 `course_id` 同步契约（三事件） | AC-16-15 |
| FR-16-08 | 扣课时数六层优先级表 | AC-16-06 |
| FR-16-09 | 三个扣课列名的保留理由 | AC-16-06 |
| FR-16-10 | 配置写权限按 5 组拆分，28 项逐项归属 | AC-16-07 |
| FR-16-11 | `dashboard.show-finance` 只读化 | AC-16-07 |
| FR-16-12 | 死列 `total_lessons` 处置 | AC-16-12 |
| FR-16-13 | 迁移注记 `M27` 起三段内容 | AC-16-09 |
| FR-16-14 | DDL / design / prd / seed 四处同步；目录 slug 统一为「票号-主题」 | AC-16-10、AC-16-13、AC-16-14、AC-16-17 |

### 11.2 业务规则

| BR | 内容 | 被哪些 FR 引用 |
|---|---|---|
| BR-16-01 | 一个校区 = 一个租户，不引入 `campus` 维度（D-02） | FR-16-02、FR-16-04 |
| BR-16-02 | 唯一键只含业务列，不含 `deleted`；软删后重新加入 = 恢复原行 | FR-16-04 |
| BR-16-03 | `0` 是哨兵值，语义「无关联」，不对应真实记录；若该列本身有业务维度含义则保留并写明 | FR-16-02 |
| BR-16-04 | 更具体者优先：班级-课程 > 班级 > 课程 | FR-16-08 |
| BR-16-05 | 课程级不可配的 5 项一律用系统内置默认，不在 `edu_course` 补列 | FR-16-05、FR-16-06 |
| BR-16-06 | 任何配置写权限不得扩大数据可见范围 | FR-16-10、FR-16-11 |
| BR-16-07 | 不得推翻 `D-28` / `D-37` / `D-38` / `D-39` / `D-52` | FR-16-06、FR-16-07 |
| BR-16-08 | 表数保持 32 张，不新增业务表 | FR-16-12 |
| BR-16-09 | 扣课以课次为准，账户余额 = 各有效批次剩余之和 | FR-16-08、FR-16-09 |
| BR-16-10 | 唯一键冲突由业务层前置校验，库层唯一键兜底 | FR-16-03 |

### 11.3 验收标准

| AC | 判定内容 | 验收命令 / 证据 |
|---|---|---|
| AC-16-01 | 「无班级」全库一种写法：`edu_lesson.class_id` 与 `edu_schedule_plan.class_id` 的 DEFAULT 均为 `NULL`，COMMENT 均为「为空 = 私教/无班」口径；`D-65` 有对应条目 | `grep -n "class_id" docs/modules/05-schedule/sql/ddl.sql` 输出两行均不含 `DEFAULT 0`；`grep -n "D-65" docs/modules/cross/07-decisions.md` 命中 |
| AC-16-02 | 10 列逐列裁决表齐全：`§4.5` 表含列名 / 文件:行 / 裁决结果，10 行无缺；裁决分布 = 2 列改 `NULL` + 8 列保留 `0` | `grep -cE "^\| [0-9]+ \| \`" docs/requirements/ALTA-25-cleanup/README.md` = 10；文档内「改 `NULL`」出现 2 次于该表裁决列、其余 8 行为「保留 `0`」 |
| AC-16-03 | 每个受影响唯一键都有「允许重复 / 必须禁止」两表 + 恢复接口 + 错误码；校验落在具体接口而非「业务层」 | 文档内 `uk_tenant_student_course_teacher`、`uk_tenant_biz_target_student` 各出现 ≥ 3 次，且各自邻接 `API-` 编号与 `1_003_` 错误码 |
| AC-16-04 | 5 项悬空 COMMENT 改为「0 = 系统内置默认 N」且 N 写明 | `grep -rn "取课程" docs/modules/04-class/sql/ddl.sql` 对 `teach_lessons` / `min_open_students` / `leave_deduct_mode` / `absent_deduct` / `capacity_overflow` 零命中 |
| AC-16-05 | `FR-04-09` 与 `04-class/design.md` 同步：8 项中仅 3 项写「覆盖课程」 | `grep -n "覆盖课程\|取课程" docs/modules/04-class/prd.md docs/modules/04-class/design.md` 命中数 = 3 |
| AC-16-06 | 优先级表覆盖 6 层；两组输入各算出唯一值 | 文档内优先级表 6 行；「班级 2.0 + 该班该课程 1.5」→ 1.5；「课程 1.0 + 其余全 0」→ 1.0 |
| AC-16-07 | 配置写权限 ≥ 3 个；28 项逐项归属无遗漏；角色矩阵有可见角色行；`dashboard.show-finance` 不在任何写权限范围 | 文档 7.3 表项数求和 = 28；`grep -c "edu:config:.*:update" docs/modules/cross/02-permissions.md` ≥ 5；`grep -n "show-finance" docs/modules/cross/02-permissions.md` 命中且所在行为只读 |
| AC-16-08 | 唯一键全量清单条数 = 全库唯一键条数，清单之外不计分 | `grep -c "UNIQUE KEY" docs/modules/*/sql/ddl.sql` 求和 = 24；文档清单行数 = 24 |
| AC-16-09 | `M27` 起迁移注记含三段内容：存量数据处理 / 约束变更顺序 / 失败回退条件 | 每条 `M27+` 注记下三段标题均存在，缺一段即不通过 |
| AC-16-10 | 四处同步：DDL 文本 / `design.md` / `prd.md` / `cross/sql/V*_seed.sql` 对同一口径表述一致 | 逐条比对，任一处表述不一致即不通过 |
| AC-16-11 | 软删恢复闭环：同一业务键「加入 → 退出 → 再加入 → 再退出」两轮，两次退出均不报唯一键冲突，全程表内 1 行 | 文档内该场景的 sequence 图与文字预期齐备，且写明第二次退出的预期结果 |
| AC-16-12 | `total_lessons` 已删除，或已改可空且注释含「废弃」 | `grep -n "total_lessons" docs/modules/03-course/sql/ddl.sql` 无输出，或输出行不含 `NOT NULL` |
| AC-16-13 | 改动只落在 `docs/`；`src/` 零改动；`CREATE TABLE` 计数 = 32 | `git diff --stat master-jdk25...HEAD` 全部路径以 `docs/` 开头；`grep -c "CREATE TABLE" docs/modules/*/sql/ddl.sql` 求和 = 32 |
| AC-16-14 | 编号单调、无重复、无跳号 | `grep -oE "(FR\|BR\|AC\|KPI)-16-[0-9]{2}" docs/requirements/ALTA-25-cleanup/README.md \| sort -u` 各前缀连续无缺号 |
| AC-16-15 | 冗余 `course_id` 三事件各有成文规则：班级移除课程 / 课程删除 / 课次改课 | 文档 2.2 与 3.4 覆盖三事件，每事件写明历史数据、新数据、错误码三项 |
| AC-16-16 | `RISK-22` 与 `RISK-23` 一号一义，全文引用不混用 | `grep -n "RISK-22\|RISK-23" docs/requirements/ALTA-25-cleanup/README.md` 每处语义与定义一致 |
| AC-16-17 | 目录 slug 已对齐「票号-主题」：全库不再出现旧 slug；`ALTA-25` 的 requirements 路径存在，architecture 路径由 design 步同步后存在 | `ls docs/requirements docs/architecture \| grep -E "^ALTA-" \| grep -vE "^ALTA-(21\|25)-"` 输出为空；`test -f docs/requirements/ALTA-25-cleanup/README.md` 返回 0；design 步合并后 `test -f docs/architecture/ALTA-25-cleanup/README.md` 返回 0 |
| AC-16-18 | `consume_course_id` 不再自相矛盾：DDL 为 `bigint NULL DEFAULT NULL`，且「必须写真实课程」有对应错误码 | `grep -n "consume_course_id" docs/modules/06-attendance/sql/ddl.sql` 所在行不含 `NOT NULL DEFAULT 0`；`grep -n "CONSUME_COURSE_REQUIRED" docs/requirements/ALTA-25-cleanup/README.md docs/modules/cross/04-errors.md` 两处均命中 |

### 11.4 指标

| KPI | 指标 | 目标值 |
|---|---|---|
| KPI-16-01 | 「0 = 取课程」悬空条数 | 0（当前 5 条） |
| KPI-16-02 | 哨兵 `0` 列裁决覆盖率 | 10/10，遗漏 0 |
| KPI-16-03 | 唯一键清单覆盖率 | 24/24 |
| KPI-16-04 | 配置项归属覆盖率 | 28/28 |
| KPI-16-05 | `src/` 改动行数 | 0 |
| KPI-16-06 | 业务表数量 | 32 |

### 11.5 风险

| RISK | 内容 | 对应门禁 |
|---|---|---|
| RISK-22 | 冗余列同步契约缺失，导致 `05-schedule/design.md:184,193` 与 `04-class/design.md:223` 互相矛盾（一号一义，与 RISK-23 不混用） | AC-16-15、AC-16-10 |
| RISK-23 | 哨兵 `0` 改 `NULL` 后业务层漏拦，导致静默重复落库（一号一义，与 RISK-22 不混用） | AC-16-03、AC-16-11 |
| RISK-24 | 文档改完但 DDL 文本 / `design.md` / `prd.md` / `cross/sql/V*_seed.sql` 四处不同步，实现各取一处，缺陷以新形式复发 | AC-16-10、AC-16-14 |
| RISK-25 | 权限拆分不彻底，仍留一条「配置写权限可改 `dashboard.show-finance`」的路径 | AC-16-07 |
| RISK-26 | 本票只改文档，开发仍按旧文档或旧模板产出，清理成果不进代码 | AC-16-13，后续实现票的上下文文件清单必须引用改后文档 |
| RISK-27 | 改 `NULL` 后唯一键放行重复行（多行 `NULL` 不冲突），重复账户 / 重复约课落库且无业务兜底 | AC-16-03、AC-16-11 |

### 11.6 待确认问题（全部已由 Jonny 关闭）

| OP | 问题 | 结论 | 关闭来源 |
|---|---|---|---|
| OP-15 | 哨兵改 `NULL` 后唯一键不再拦重复，是否接受 | 改：逐列裁决（`D-65`）——2 列改 `NULL`（`edu_schedule_plan.class_id`、`edu_lesson_student.consume_course_id`），8 列保留 `0` 并逐列写明语义；重复校验由业务层前置拦截，逐唯一键写明接口与错误码 | 封版 I · A1 + 2026-12-08 验收裁决三·1 / P2 |
| OP-16 | 5 项悬空继承是补课程列还是改内置默认 | 不改（不补列）：课程级不可配，改为「0 = 系统内置默认 N」 | 封版 I · A2 |
| OP-17 | 班级级 `deduct_lessons` 与班级-课程级 `dec_lessons` 同时非 0 谁赢 | 改：班级-课程级优先，更具体者覆盖 | 封版 I · A3 |
| OP-18 | 配置写权限拆分给谁；`dashboard.show-finance` 如何处置 | 改：写权限只给校长（本 PRD 细化为 5 组，财务/教务/顾问按组持有）；该项禁止由配置写权限修改；「角色-数据范围」另开票 | 封版 I · A4 |
| OP-19 | 唯一键软删口径含不含 `deleted` | 改：不含 `deleted`；软删后重新加入 = 恢复原行 | 封版 II · 1 |

> 本票无新增待确认项。表中三处口径（部分免扣 50% 不可配置、可超额不设比例上限、哨兵逐列裁决）已由 2026-12-08 验收裁决定稿，不再是待签字项。

## 12. 编号说明

- `FR-` / `BR-` / `AC-` / `KPI-` 采用模块号段 `16`：全库现有 `FR-01-xx`–`FR-15-xx`、`AC-01-xx`–`AC-15-xx`，无 `16` 号段，本票从 `16` 起，与封版 I 指定的 `AC-16-01` 起一致。
- `RISK-` 接 `cross/08-risks.md` 现最大号 `RISK-21`，本票 `RISK-22` 起；其中 `RISK-22` / `RISK-23` 的含义由封版 II 第 3 条固定，不得互换。
- `OP-` 接 `cross/09-open-questions.md` 现最大号 `OP-14`，本票 `OP-15`–`OP-19` 已全部关闭，未新增。
- `D-` 决策号段由设计稿占用 `D-53`–`D-65`；本 PRD 引用的哨兵逐列口径为 `D-65`；`M` 迁移注记从 `M27` 起（`MIGRATION-NOTES.md` 现最大号 `M26`，无连字符、无前导零）。
