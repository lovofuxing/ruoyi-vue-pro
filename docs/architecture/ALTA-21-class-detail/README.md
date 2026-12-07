# ALTA-21 班级详情（六页签）与课后作业模块 · 架构设计

- 票号：ALTA-21（父票 ALTA-11）
- 步骤：设计分析
- 分支：`docs/alta-21-design`，目标分支 `master-jdk25`
- 定稿日期：2026-12-02

## 0. 输入、口径与缺口

### 0.1 本设计读取的既有事实

| 来源 | 用途 |
|---|---|
| ALTA-21 票面（本票描述） | 六页签口径、作业模块首发范围、编号前缀要求 |
| `docs/modules/04-class/design.md` | TBL-07 / TBL-08 / TBL-26、API-048–058、D-37 / D-38 课程集合口径 |
| `docs/modules/05-schedule/design.md` | TBL-09 / TBL-10 / TBL-11、API-060–078、课次与排课计划字段 |
| `docs/modules/06-attendance/design.md` | TBL-12 / TBL-13、API-079–085、点名与扣课链路 |
| `docs/modules/14-reservation/design.md` | TBL-27 `edu_reservation`、`biz_type` / `status` 取值 |
| `docs/modules/cross/*` | 权限点、菜单、错误码、决策、风险、多租户、禁止改动区、UI 风格 |
| `docs/modules/cross/sql/V1__edu_menu_seed.sql` | 已存在隐藏菜单 `30191`「班级详情」`/edu/class/detail/:id` |

### 0.2 缺口（必须记录，不由本设计代为补全）

1. **本票没有任何评论**，因此不存在票面要求的「PRD 路径与 PR 链接」。`docs/requirements/` 目录在仓库中不存在。本设计的需求基线取自 ALTA-21 票面描述 + 上述既有模块设计稿，字段清单在第 3.3 节按「界面字段 → 表字段」反向重建。
2. **PRD 未定稿前，第 3.3 节的字段映射是设计的输入假设**。PRD 出稿后若有字段增删，按变更单改本文件与本票实现票，不在实现阶段静默调整。
3. `API-079` 在既有 docs 中被两个模块同时占用：`04-class/design.md` 的转班接口与 `06-attendance/design.md` 的 `/lesson-student/list-by-lesson`。本设计不修复该历史冲突（修复需改 06 的编号并同步 3 处引用，属独立票），但**新接口从 `API-146` 起编，不复用 `API-079`**。见 RISK-16。

### 0.3 本次增量总览

| 类别 | 增量 |
|---|---|
| 新增接口 | 9 个：`API-146`–`API-154` |
| 复用接口的增量字段 | `API-065` 加可选 `classId`；`API-077` 加可选 `classId` 与响应 `rules` / `generatedCount`；`API-079`（06）响应字段补 9 项；`API-064` 加可选 `classId` / `lessonDateFrom` / `lessonDateTo` 与响应 `expectedCount` / `capacity` / `reservedCount` |
| 新增数据表 | 3 张：`TBL-30` `edu_homework`、`TBL-31` `edu_homework_record`、`TBL-32` `edu_homework_target` |
| 新增权限点 | 3 个：`PERM-079`–`PERM-081` |
| 新增菜单行 | 3 行：页面 `30143`、按钮 `30257` / `30258` |
| 新增错误码 | 3 条：`HOMEWORK_NOT_EXISTS`、`HOMEWORK_STATUS_INVALID`、`HOMEWORK_RECORD_NOT_EXISTS` |
| 新增决策 | 14 条：`D-39`–`D-52` |
| 新增风险 | 6 条：`RISK-16`–`RISK-21` |
| 新增配置项 | 0 项（`yudao.edu.*` 11 项不变；`edu_tenant_config` 28 项不变） |
| 表结构改动 | 0 处（既有表一列不改） |

## 1. 页面结构与路由

### 1.1 班级详情从弹窗改为独立页

- 现行：班级列表「详情」打开 `VbenModal w-[900px]`，内含「基本信息 + 课程明细 + 学员」三个页签（`docs/modules/04-class/ui/README.md:19` 明确写「不单独出页」）。
- 本设计：班级详情改为独立页，六个页签。理由见 `D-39`。
- 路由复用已存在的隐藏菜单行 `30191`（`system_menu`：`path=/edu/class/detail/:id`、`component=edu/class/detail`、`visible=0`、`status=0`）。**不新增路由行、不改该菜单行**。
- 列表跳转：`router.push({ name: 'EduClassDetail', params: { id: row.id } })`。
- 新增/编辑班级仍为 `VbenModal w-[900px]`，形态不变。
- 页签切换不改变路由，当前页签记在组件状态，不写 URL query。

### 1.2 六页签与数据来源

| 序号 | 页签 | 数据接口 | 页签可见所需权限 |
|---|---|---|---|
| 1 | 基本信息 | `API-051` + `API-058` | `edu:class:query`（页面入口已保证） |
| 2 | 学员 | `API-054` | `edu:class:query` |
| 3 | 排课信息（计划段 + 课次段） | `API-077`（加 `classId`）+ `API-064`（加 `classId`） | `edu:schedule:query`；课次段另需 `edu:lesson:query` |
| 4 | 班级课表 | `API-065`（加 `classId`） | `edu:lesson:query` |
| 5 | 上课记录 | `API-146`（新增） | `edu:attendance:query` |
| 6 | 课后作业（列表 + 名单抽屉） | `API-147`（新增，含汇总；`classId` 语义 = 布置对象包含本班）、`API-153`（名单）、`API-154`（保存，需 `edu:homework:record`） | `edu:homework:query` |

权限不足的页签在 `Tabs` 中不渲染（不是渲染后点开报 403）。判断依据为登录后 `/system/auth/get-permission-info` 返回的权限集合，前端 `v-access:code` 指令。

### 1.3 页签懒加载

首屏只请求「基本信息」与「学员」两个页签的数据；第 3–6 页签在首次激活时请求，之后缓存本次会话结果。课表页签默认加载当前自然月。

## 2. 接口契约

通用约定（沿用既有模块设计稿）：`@Valid` 失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个接口必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

### 2.1 新增接口 `API-146` 班级上课记录分页

| 项 | 内容 |
|---|---|
| 路径 | `GET /admin-api/edu/class/lesson-record-page` |
| 方法 | GET |
| 权限点 | `edu:attendance:query`（`PERM-009`，复用，不新增） |
| 入参 | `EduClassLessonRecordPageReqVO`：`classId` Long 必填；`pageNo` Integer 默认 1；`pageSize` Integer 默认 20，上限 100；`dateFrom` LocalDate 可空；`dateTo` LocalDate 可空 |
| 出参 | `PageResult<EduClassLessonRecordRespVO>` |
| 错误码 | `CLASS_NOT_EXISTS` 1_003_005_000；`EDU_PARAM_ERROR` 1_003_000_000 |
| 说明 | 只返回 `edu_lesson.status = 1`（已上课）且 `deleted = 0` 的课次；按 `lesson_date DESC, start_time DESC, id DESC` 排序；`dateFrom` / `dateTo` 同时为空时不限日期区间 |

`EduClassLessonRecordRespVO` 字段：

| 字段 | 类型 | 来源 |
|---|---|---|
| `lessonId` | Long | `edu_lesson.id` |
| `lessonDate` | LocalDate | `edu_lesson.lesson_date` |
| `startTime` / `endTime` | LocalTime | `edu_lesson.start_time` / `end_time` |
| `courseId` / `courseName` | Long / String | `edu_lesson.course_id` / `edu_course.name` |
| `teacherId` / `teacherName` | Long / String | `edu_lesson.teacher_id` / `system_users.nickname`（经 `AdminUserApi` 批量取） |
| `classroom` | String | `edu_lesson.classroom` |
| `expectedCount` | Integer | 名单行数 `COUNT(edu_lesson_student.id)` |
| `presentCount` | Integer | `SUM(status IN (1,4))`（出勤 + 补课） |
| `absentCount` | Integer | `SUM(status = 2)` |
| `leaveCount` | Integer | `SUM(status = 3)` |
| `uncheckedCount` | Integer | `SUM(status = 0)` |
| `deductLessons` | BigDecimal | `SUM(dec_lessons) WHERE deducted = 1` |
| `checkTime` | LocalDateTime | `MAX(edu_lesson_student.check_time)` |
| `operatorId` / `operatorName` | Long / String | `check_time` 最大行的 `operator_id` / `system_users.nickname`；`check_time` 相同时取 `id` 最大行 |

实现约束：一次分页查询用「课次分页 + 按 `lesson_id` 集合做一次聚合子查询」两段完成，禁止逐行查询名单（N+1）。聚合走 `idx_tenant_class_date(tenant_id, class_id, lesson_date)` 与 `uk_tenant_lesson_student(tenant_id, lesson_id, student_id)`。

### 2.2 新增接口 `API-147` 作业分页

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/page` |
| 方法 | `GET` |
| 入参 | `EduHomeworkPageReqVO`：`classId`（`Long`，可空，语义 = 布置对象包含该班级）、`lessonId`（`Long`，可空）、`status`（`Integer`，可空，0/1/2）、`title`（`String`，可空，≤100，右模糊，`%` 与 `_` 转义）、`publishTimeBegin` / `publishTimeEnd`（`LocalDateTime`，可空）、`pageNo`（默认 1）、`pageSize`（默认 20，1–100） |
| 出参 | `EduHomeworkPageRespVO`：`list`（`EduHomeworkRespVO` 数组）、`total`、`summary`（`EduHomeworkSummaryRespVO`，`classId` 为空时为 `null`）；`list` 元素字段：`id`、`targets`（`targetType` / `targetId` / `targetName`）、`targetSummary`、`lessonId`、`lessonDate`、`title`、`publishTime`、`dueTime`、`status`（含读时兜底）、`expectedCount`、`submittedCount`、`gradedCount`、`attachCount`、`creatorName`、`createTime`；`summary` 字段：`homeworkCount`、`expectedCount`、`submittedCount`、`gradedCount` |
| 错误码 | `EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:query`（`PERM-079`） |

统计三列由当页 `homeworkId` 集合一次 `GROUP BY` 聚合（`应交` = 记录行数、`已交` = `status IN (1,2)`、`已批改` = `status = 2`），禁止逐行查询；`summary` 受同一筛选条件约束，一次聚合返回目标包含该班的全部作业合计（`D-51`）。排序 `status ASC, COALESCE(publish_time, create_time) DESC, id DESC`（`status = 0` 草稿整体置顶，其余按发布时间倒序；`status` 筛选按读时兜底状态生效，条件见 `docs/modules/15-homework/design.md` §2.7）。布置对象、班级名、学员名、布置人姓名各一次批量查询（`edu_homework_target` 按当页 `homeworkId` 集合、`edu_class` / `edu_student` 按 `targetId` 集合、`AdminUserApi#getUserMap` 按 `creator` 集合），禁止逐行查询；`targetSummary` 拼接规则见 `docs/modules/15-homework/design.md` §2.1。`classId` 过滤用 `EXISTS (SELECT 1 FROM edu_homework_target t WHERE t.homework_id = edu_homework.id AND t.target_type = 1 AND t.target_id = #{classId} AND t.deleted = b'0')`，不 JOIN `edu_class`；班级不存在或属他租户时返回空分页，不返回 `CLASS_NOT_EXISTS`——列表查询不做存在性校验，存在性只在写接口与详情里校验。

### 2.3 新增接口 `API-148` 作业详情

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/get` |
| 方法 | `GET` |
| 入参 | `id`（`Long`，必填，`@RequestParam`） |
| 出参 | `EduHomeworkRespVO`：`API-147` 响应全部字段 + `content`（`String`）、`attachUrls`（`List<String>`）；布置对象只经 `targets` 返回，无 `classId` / `className` / `classStatus` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:query`（`PERM-079`） |

编辑回显与只读详情共用。查不到或属他租户统一返回 `HOMEWORK_NOT_EXISTS`，不返回 403（`C-04`）。

### 2.4 新增接口 `API-149` 作业新增

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/create` |
| 方法 | `POST` |
| 入参 | `EduHomeworkSaveReqVO`（`id` 不传）：`targets`（`List<EduHomeworkTargetReqVO>`，元素 `targetType` / `targetId`）、`lessonId`、`title`、`content`、`attachUrls`、`dueTime` |
| 出参 | `Long`（新建作业编号） |
| 错误码 | `CLASS_NOT_EXISTS` `1_003_005_000`、`STUDENT_NOT_EXISTS` `1_003_001_000`、`LESSON_NOT_EXISTS` `1_003_006_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |

校验：`targets` 必填 1–20 项，`targetType` 只允许 1 / 2，同一 `(targetType, targetId)` 不重复；班级目标必须存在、未删除且 `status ≠ 3 已取消`，学员目标必须存在且未删除（`STUDENT_NOT_EXISTS`）；`lessonId` 可空，填了必须存在且 `edu_lesson.class_id` 在班级目标集合内，没有班级目标时必须为空；`title` 去首尾空格后 1–100；`content` ≤2000；`attachUrls` ≤5 个、每个 ≤200 字符、元素去重；`dueTime` 必填且晚于当前时间。新建即 `status = 0` 草稿，不写 `publish_time`，不写任何学员维度数据。

### 2.5 新增接口 `API-150` 作业修改

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/update` |
| 方法 | `PUT` |
| 入参 | `EduHomeworkSaveReqVO`（`id` 必填） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_STATUS_INVALID` `1_003_015_001`、`CLASS_NOT_EXISTS` `1_003_005_000`、`STUDENT_NOT_EXISTS` `1_003_001_000`、`LESSON_NOT_EXISTS` `1_003_006_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |

只有 `status = 0` 可改；`status ∈ {1, 2}` 返回 `HOMEWORK_STATUS_INVALID`，需先撤回（`D-44`）。`targets` 全量覆盖：按差量对齐写 `edu_homework_target`（交集不动、缺失插入、已逻辑删除的就地复活、多余置删，见 `RISK-21`），作业与目标同事务；覆盖后 `lessonId` 必须属于新集合中的某个班级目标。

### 2.6 新增接口 `API-151` 发布与撤回

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/status` |
| 方法 | `PUT` |
| 入参 | `EduHomeworkStatusReqVO`：`id`（`Long`，必填）、`status`（`Integer`，必填，1 发布 / 0 撤回） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_STATUS_INVALID` `1_003_015_001`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |

发布：`0 → 1` 并写 `publish_time = 当前时间`，要求 `due_time > 当前时间`。撤回：`1 → 0` 并清空 `publish_time`。`status = 2` 或取值不在 {0,1} 返回 `HOMEWORK_STATUS_INVALID`。实现用条件更新 `UPDATE ... SET status = #{target}, publish_time = #{t} WHERE id = #{id} AND status = #{expected} AND deleted = 0`，按影响行数判定，并发双击只成功一次（`D-44`）。

### 2.7 新增接口 `API-152` 作业删除

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/delete` |
| 方法 | `DELETE` |
| 入参 | `id`（`Long`，必填，`@RequestParam`） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_STATUS_INVALID` `1_003_015_001`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:publish`（`PERM-080`） |

只有 `status = 0` 可删，逻辑删除 `deleted = 1`；`status ∈ {1, 2}` 返回 `HOMEWORK_STATUS_INVALID`。不级联删除任何表。

### 2.8 新增接口 `API-153` 作业记录分页

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/record-page` |
| 方法 | `GET` |
| 入参 | `EduHomeworkRecordPageReqVO`：`homeworkId`（`Long`，必填）、`status`（`Integer`，可空，0/1/2）、`pageNo`（默认 1）、`pageSize`（默认 100，1–100） |
| 出参 | `PageResult<EduHomeworkRecordRespVO>`：`id`、`homeworkId`、`studentId`、`studentName`、`status`、`submitTime`、`score`、`remark`、`inClass` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:query`（`PERM-079`） |

「查看名单」抽屉的数据源。作业不存在或属他租户返回 `HOMEWORK_NOT_EXISTS`；草稿作业返回空分页（草稿不生成记录行）。学员姓名按 `studentId` 集合一次批量查 `edu_student`（`deleted = 0`），禁止逐行查询；已退班学员照常返回并标注（`RISK-20`）。`inClass`（`Boolean`）分两类：指定学员（`target_type = 2`）恒 `true`；班级目标展开的学员用作业全部班级目标的 `target_id` 集合加当页 `studentId` 集合查 `edu_class_student`，存在 `status = 1 在读` 且 `deleted = 0` 的行即 `true`，否则 `false`；一次批量查得，不 JOIN 进主查询。排序 `status ASC, student_id ASC`。

### 2.9 新增接口 `API-154` 作业记录批量保存

| 项 | 内容 |
|---|---|
| 路径 | `/admin-api/edu/homework/record-save` |
| 方法 | `PUT` |
| 入参 | `EduHomeworkRecordSaveReqVO`：`homeworkId`（`Long`，必填）、`items`（`List<EduHomeworkRecordItemVO>`，1–100 项，元素字段 `studentId` 必填、`status` 必填 0/1/2、`score` 可空 0.0–100.0 一位小数、`remark` 可空 ≤255） |
| 出参 | `Boolean` |
| 错误码 | `HOMEWORK_NOT_EXISTS` `1_003_015_000`、`HOMEWORK_RECORD_NOT_EXISTS` `1_003_015_002`、`EDU_PARAM_ERROR` `1_003_000_000` |
| 权限点 | `edu:homework:record`（`PERM-081`） |

单事务批量提交；`items` 内 `studentId` 重复返回 `EDU_PARAM_ERROR`。逐条按 `(tenant_id, homework_id, student_id)` 条件更新，记录行不存在返回 `HOMEWORK_RECORD_NOT_EXISTS`。**只更新、不插入、不删除**：名单由发布时生成（`D-50`）。作业已逻辑删除返回 `HOMEWORK_NOT_EXISTS`；**作业已截止仍允许补登记与批改**（`D-49`）。`status = 2` 时 `score` 必填、`remark` 可空；`status ∈ {0, 1}` 时清空 `score` / `remark`。`submit_time` 写入口径：`0→1`/`0→2` 写当前时间，`1→2` 保留，`→0` 清空。

### 2.10 读时截止兜底

`API-147` 与 `API-148` 返回前统一调用 `resolveStatus(dueTime, status)`：`status = 1 且 dueTime < 当前时间` 时响应 `2`，库中值不变（`D-45`）。写接口一律以库中 `status` 为准，兜底只影响响应，不影响 `API-150` / `API-151` / `API-152` 的判定；也不影响 `API-153` / `API-154`——登记与批改只看作业是否被逻辑删除（`D-49`）。

### 2.11 复用接口的增量（不新增接口）

| 接口 | 增量 | 兼容性 |
|---|---|---|
| `API-065 GET /admin-api/edu/lesson/calendar` | `EduLessonCalendarReqVO` 增加可选 `classId`（Long）。传了就只返回该班课次；不传行为不变（全校课表）。`dateFrom` / `dateTo` 必填，区间 ≤ 62 天。响应 `EduLessonCalendarRespVO` 固定包含 `lessonId`、`classId`、`className`、`courseId`、`courseName`、`teacherId`、`teacherName`、`classroom`、`lessonDate`、`startTime`、`endTime`、`status`、`decCount`、`capacity`、`reservedCount`、`openReserve`、`conflictFlag` | 仅加可选入参和响应字段；权限仍 `edu:lesson:query` |
| `API-077 GET /admin-api/edu/schedule-plan/page` | `EduSchedulePlanPageReqVO` 增加可选 `classId`（Long）；`EduSchedulePlanRespVO` 增加 `rules`（List，元素 `weekDay`、`startTime`、`endTime`、`teacherId`、`teacherName`、`classroom`，按 `weekDay` 升序、`startTime` 升序）与 `generatedCount`（Long，`COUNT(edu_lesson WHERE schedule_id = plan.id AND deleted = 0)`） | 仅加可选入参和响应字段；权限仍 `edu:schedule:query` |
| `API-064 GET /admin-api/edu/lesson/page` | `EduLessonPageReqVO` 增加可选 `classId`（Long）、`lessonDateFrom` / `lessonDateTo`（`LocalDate`，含端点）；`EduLessonRespVO` 增加 `expectedCount`（该班 `status = 1 在读` 人数）、`capacity`（`reserve_capacity = 0` 取班级 `capacity`）、`reservedCount`（口径同 `API-065` / `API-071`，共用同一 SQL 片段）；`classId` 非空时排序固定 `lesson_date DESC, start_time DESC, id DESC` | 仅加可选入参与响应字段；权限仍 `edu:lesson:query`；三个聚合按当页 `lessonId` 一次 `IN` 批量查询，禁止 N+1 |
| `API-061` / `API-068` / `API-062`（05，既有写接口） | 只补错误码列，不改出入参与语义：`API-061` 与 `API-068` 在改动排课字段时对 `status = 1` 返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003、对 `status ∈ {2,3}` 返回 `LESSON_STATUS_INVALID` 1_003_006_004；`API-062` 对 `status = 1` 返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003 | 路径、方法、权限点、既有语义全不变（`D-47` / `D-48`）；`API-062` 对 `status = 3` 仍可删，与 `FR-05-13` 一致 |
| `API-079 GET /admin-api/edu/lesson-student/list-by-lesson`（06） | 响应 `EduLessonStudentRespVO` 必须包含 `studentId`、`studentName`、`status`、`decLessons`、`deducted`、`consumeCourseId`、`consumeCourseName`、`checkTime`、`operatorName` | 上课记录抽屉直接复用；缺字段由 06 模块补，不新增接口 |

`capacity` 与 `reservedCount` 口径（课表格）：`capacity = reserve_capacity == 0 ? edu_class.capacity : reserve_capacity`；`reservedCount = COUNT(edu_reservation WHERE biz_type = 1 AND target_id = lesson.id AND status IN (0, 1, 5))`，即「待确认 / 已确认 / 待审核」占座中，`2 已取消`、`3 已上课`、`4 爽约` 不占座。该口径与 `API-071` 的 `reservedCount` 必须共用同一个 SQL 片段，禁止两处各写一遍。

### 2.12 `API-146` 与 `API-085` 的差异（必须逐条对齐）

| 维度 | `API-085` `/lesson-student/student-page?studentId=` | `API-146` `/class/lesson-record-page?classId=` |
|---|---|---|
| 查询主体 | 学员 | 班级 |
| 返回粒度 | 学员 × 课次（一行一个学员在一次课次里的点名结果） | 课次（一行一次课，含该课次的人数与扣课汇总） |
| 数据源 | `edu_lesson_student` 为主表 | `edu_lesson` 为主表 + `edu_lesson_student` 聚合 |
| 筛选状态 | 不过滤课次状态，返回全部点名行 | 只返回 `edu_lesson.status = 1` 已上课 |
| 权限点 | `edu:attendance:query` | `edu:attendance:query`（相同） |
| 使用页面 | 学员详情「上课记录」页签 | 班级详情「上课记录」页签 |
| 下钻 | 无 | 行内「查看名单」调 `API-079`（06） |

结论：两个接口维度不同、不可互相替代；`API-146` 不返回学员级明细，`API-085` 不返回课次级汇总。

### 2.13 接口与权限点对照

| 接口 | 权限点 | 权限点编号 |
|---|---|---|
| `API-146` | `edu:attendance:query` | `PERM-009` |
| `API-147` / `API-148` | `edu:homework:query` | `PERM-079` |
| `API-149` / `API-150` / `API-151` / `API-152` | `edu:homework:publish` | `PERM-080` |
| `API-153` | `edu:homework:query` | `PERM-079` |
| `API-154` | `edu:homework:record` | `PERM-081` |
| `API-065`（增量） | `edu:lesson:query` | `PERM-008` |
| `API-077`（增量） | `edu:schedule:query` | `PERM-011` |
| `API-079`（06，复用） | `edu:attendance:query` | `PERM-009` |
| `API-064`（增量） | `edu:lesson:query` | `PERM-008` |
| `API-061` / `API-068`（复用） | `edu:lesson:update` | `PERM-047` |
| `API-062`（复用） | `edu:lesson:delete` | `PERM-046` |

## 3. 数据模型

### 3.1 `TBL-30` `edu_homework`

- 说明：课后作业（机构侧布置）
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，`D-02`）
- DO：`HomeworkDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `lesson_id` | `bigint` | YES | `NULL` | 关联课次；填了必须属于某个班级目标，无班级目标时必须为空 |
| `title` | `varchar(100)` | NO | `NULL` | 作业标题 |
| `content` | `varchar(2000)` | YES | `''` | 作业内容 |
| `attach_urls` | `varchar(1100)` | YES | `''` | 附件地址，英文逗号分隔，≤5 个，每个 ≤200 字符；最坏 5×200 + 4 个分隔符 = 1004 字符 |
| `publish_time` | `datetime` | YES | `NULL` | 发布时间；草稿为空 |
| `due_time` | `datetime` | NO | `NULL` | 截止时间 |
| `status` | `tinyint` | NO | `0` | 状态：0 草稿 / 1 已发布 / 2 已截止 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_lesson` | `tenant_id`, `lesson_id` |
| 普通 | `idx_tenant_status_due` | `tenant_id`, `status`, `due_time` |

`idx_tenant_status_due` 供截止任务扫描 `status = 1 AND due_time < NOW()` 使用。
### 3.1.1 `TBL-32` `edu_homework_target`

- 说明：作业布置对象（`D-52`）。`target_type = 1` 指向班级，`2` 指向学员；本表是「作业发给谁」的唯一真相，`edu_homework` 不保留 `class_id`。
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，`D-02`）
- DO：`HomeworkTargetDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `homework_id` | `bigint` | NO | `NULL` | 作业编号 |
| `target_type` | `tinyint` | NO | `NULL` | 1 班级 / 2 学员 |
| `target_id` | `bigint` | NO | `NULL` | `target_type = 1` 指向 `edu_class.id`；`= 2` 指向 `edu_student.id` |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_homework_target` | `tenant_id`, `homework_id`, `target_type`, `target_id`, `deleted` |
| 普通 | `idx_tenant_target` | `tenant_id`, `target_type`, `target_id` |

`idx_tenant_target` 供 `API-147` 的 `classId` 过滤（`target_type = 1`）与学员维度反查作业使用，不能省。`deleted` 进唯一键后，修改作业的 `targets` 全量覆盖必须按差量对齐实现（交集不动、缺失插入、已逻辑删除的就地复活、多余置删），否则第二次移除同一目标会撞唯一键（`RISK-21`）。



### 3.2 字段清单与界面逐项对应

PRD 见 `docs/modules/15-homework/prd.md` §4.1。下表把界面字段逐项对到表列，作为 PRD 字段清单与实现映射的对照基线。

**页签 3 排课信息**

| 界面字段 | 来源表.字段 | 说明 |
|---|---|---|
| 星期时段 | `edu_schedule_rule.week_day` + `start_time` / `end_time` | 多条规则按 `week_day`、`start_time` 升序，用「；」连接 |
| 生效起止 | `edu_schedule_plan.start_date` / `end_date` | `YYYY-MM-DD ~ YYYY-MM-DD` |
| 每课次扣课时 | `edu_schedule_plan.dec_lessons` | 1 位小数 |
| 教师·教室 | `edu_schedule_rule.teacher_id` / `classroom` | 老师姓名经 `AdminUserApi` 取 `system_users.nickname`；同一条规则展示「老师 / 教室」 |
| 状态 | `edu_schedule_plan.status` | 0 草稿 / 1 已生成 / 2 已停用 |
| 已生成课次数 | `generatedCount`（`API-077` 新增聚合） | `COUNT(edu_lesson WHERE schedule_id = plan.id AND deleted = 0)` |
| 计划名称 | `edu_schedule_plan.name` | 列表首列 |
| 课程 | `edu_schedule_plan.course_id` → `edu_course.name` | 列表列 |

**页签 3 排课信息 · 课次段**（数据源 `API-064` 加 `classId`）

| 界面字段 | 来源表.字段 | 说明 |
|---|---|---|
| 日期 | `edu_lesson.lesson_date` | 排序第一键，倒序 |
| 时间 | `edu_lesson.start_time` / `end_time` | `HH:mm-HH:mm` |
| 课程 | `edu_lesson.course_id` → `edu_course.name` | 批量取课程名 |
| 老师 | `edu_lesson.teacher_id` → `system_users.nickname` | 经 `AdminUserApi#getUserMap` 一次批量取 |
| 教室 | `edu_lesson.classroom` | 空值显示 `—` |
| 状态 | `edu_lesson.status` | 0 待上课 / 1 已点名 / 2 已取消 / 3 已停课 |
| 应到/已约 | `expectedCount` / `reservedCount`（`API-064` 新增聚合） | 应到 = 该班在读学员数；已约 = `edu_reservation` 中 `biz_type = 1` 且 `status IN (0,1,5)` 的占用数，与 `API-065` / `API-071` 共用同一 SQL 片段 |
| 操作 | 无库字段 | 查看名单 / 修改 / 删除，按 `edu_lesson.status` 置灰 |

**页签 4 班级课表**

| 界面字段 | 来源表.字段 |
|---|---|
| 日期 | `edu_lesson.lesson_date` |
| 时间 | `edu_lesson.start_time` / `end_time` |
| 课程 | `edu_lesson.course_id` → `edu_course.name` |
| 老师 | `edu_lesson.teacher_id` → `system_users.nickname` |
| 教室 | `edu_lesson.classroom` |
| 已约·容量 | `reservedCount` / `capacity`（§2.9 口径） |
| 状态 | `edu_lesson.status`（0 待上课 / 1 已点名 / 2 已取消 / 3 已停课，界面文案按页签口径映射） |

**页签 5 上课记录**

| 界面字段 | 来源 |
|---|---|
| 日期 / 时间 | `edu_lesson.lesson_date` / `start_time` / `end_time` |
| 课程 / 老师 | `edu_lesson.course_id`、`teacher_id` |
| 应到 / 实到 / 缺勤 / 请假 | `API-146` 的 `expectedCount` / `presentCount` / `absentCount` / `leaveCount` |
| 扣课合计 | `deductLessons` |
| 点名时间 / 点名人 | `checkTime` / `operatorName` |
| 查看名单抽屉 | `API-079`（06）：学员 / 签到状态 / 实扣课时 / 消费课程 |

**页签 6 课后作业 / 作业列表**

| 界面字段 | 来源表.字段 |
|---|---|
| 标题 | `edu_homework.title` |
| 布置对象 | `edu_homework_target`（按当页 `homeworkId` 一次批量取 `target_type` / `target_id`）→ 班级名取 `edu_class.name`、学员名取 `edu_student.name`；列表展示 `targetSummary` |
| 关联课次 | `edu_homework.lesson_id` → `edu_lesson.lesson_date` + `edu_lesson.start_time` |
| 发布时间 / 截止时间 | `edu_homework.publish_time` / `due_time` |
| 状态 | `edu_homework.status` |
| 附件数 | `edu_homework.attach_urls` 按逗号拆分后的长度（`API-147` 的 `attachCount`） |
| 布置人 | `edu_homework.creator` → `system_users.nickname` |

**布置作业弹窗**

| 表单字段 | 来源表.字段 | 校验 |
|---|---|---|
| 布置对象 | `edu_homework_target`（`target_type` / `target_id`） | 必填 1–20 项；班级 / 学员二选一，不混选；详情页内预置当前班、可增删改 |
| 关联课次 | `edu_homework.lesson_id` | 可空；仅班级目标恰好 1 个时可用，下拉只列该班 `status ∈ {0,1}` 的课次 |
| 标题 | `edu_homework.title` | 必填，1–100 |
| 内容 | `edu_homework.content` | 可空，≤2000 |
| 附件 | `edu_homework.attach_urls` | ≤5 个，走 `infra_file` 上传 |
| 截止时间 | `edu_homework.due_time` | 必填，晚于当前时间 |

**作业名单抽屉（`API-153` / `API-154`）**

| 界面字段 | 来源表.字段 | 校验 |
|---|---|---|
| 学员 | `edu_homework_record.student_id` → `edu_student.name` | 只读；来自发布时的在册快照 |
| 状态 | `edu_homework_record.status` | 必填，0 未交 / 1 已交 / 2 已批改 |
| 分数 | `edu_homework_record.score` | `status = 2` 必填，0.0–100.0，一位小数 |
| 评语 | `edu_homework_record.remark` | 可空，≤255 |
| 标记已交时间 | `edu_homework_record.submit_time` | 由服务端写，界面只读展示 |
| 在读状态 | 指定学员恒 `true`；其余按作业班级目标集合 + `student_id` 集合一次批量查 `edu_class_student`（`API-153` 出参 `inClass`） | 只读；`inClass = false` 时姓名后显示「已退班」灰字（`RISK-20`） |

### 3.3 表清单变动

| 动作 | 表 | 说明 |
|---|---|---|
| 新增 | `TBL-30` `edu_homework` | 见 §3.1 |
| 新增 | `TBL-31` `edu_homework_record` | 作业-学员记录（应交名单 + 完成情况 + 批改）；字段与索引见 `docs/modules/15-homework/design.md` §1 |
| 新增 | `TBL-32` `edu_homework_target` | 布置对象（班级 / 指定学员），布置对象的唯一真相（`D-52`）；见 §3.1.1 |
| 改动 | 无 | 既有 29 张表一列不改、一个索引不改 |

## 4. 多租户与校区

### 4.1 口径

**一个校区 = 一个租户**（`D-02`）。系统没有 `campus` 表、没有 `campus_id` 字段。开第二个校区 = 平台新开一个租户，两租户数据完全隔离。

### 4.2 落库规则

- 本期新增三张表：`TBL-30 edu_homework`、`TBL-31 edu_homework_record` 与 `TBL-32 edu_homework_target`，均 `tenant_id bigint NOT NULL DEFAULT 0`，DO `extends TenantBaseDO`，禁止 `extends BaseDO`，禁止 `@TenantIgnore`。三张表都没有校区字段（一校区 = 一租户）。
- `TBL-30` 无跨行唯一约束的业务键，不建唯一键；`TBL-31` 有唯一键 `uk_tenant_homework_student(tenant_id, homework_id, student_id, deleted)`，用于发布补齐时的幂等；`TBL-32` 有唯一键 `uk_tenant_homework_target(tenant_id, homework_id, target_type, target_id, deleted)`，用于发布展开与修改覆盖的幂等（差量对齐见 `RISK-21`）。
- 普通索引一律 `(tenant_id, ...)` 前缀：`TBL-30` 两个 `idx_tenant_lesson(tenant_id, lesson_id)`、`idx_tenant_status_due(tenant_id, status, due_time)`；`TBL-31` 一个 `idx_tenant_student(tenant_id, student_id)`；`TBL-32` 一个 `idx_tenant_target(tenant_id, target_type, target_id)`。

### 4.3 查询过滤

- `TenantLineInnerInterceptor` 自动给 SQL 追加 `tenant_id = ?`，业务代码不手写租户条件。
- 本设计新增接口的出入参均不出现 `tenantId`。
- `API-146` 用 `classId` 校验班级：`edu_class` 查不到或属他租户返回 `CLASS_NOT_EXISTS`；`API-152` 用 `id` 删除作业：`edu_homework` 查不到或属他租户返回 `HOMEWORK_NOT_EXISTS`。两者都不返回 403，避免泄露存在性（`C-04`）。

### 4.4 缓存与定时任务

- 新增缓存键统一 `edu:tenant:{tenantId}:homework:<key>`，禁止全局键。作业名单不做缓存（`API-153` 直查）。
- 截止任务（`D-45`）逐租户执行：`TenantUtils.execute(tenantId, ...)` 包裹，租户列表来自 `system_tenant` 中 `status = 0` 的租户。

## 5. 权限点与菜单

### 5.1 新增权限点

| 编号 | 权限码 | 名称 | 类型 | 所属菜单 id |
|---|---|---|---|---|
| `PERM-079` | `edu:homework:query` | 课后作业 | 菜单 | `30143` |
| `PERM-080` | `edu:homework:publish` | 布置 / 修改 / 发布 / 撤回 / 删除作业 | 按钮 | `30257` |
| `PERM-081` | `edu:homework:record` | 登记与批改作业 | 按钮 | `30258` |

权限码与接口的绑定：`edu:homework:query` → `API-147` / `API-148` / `API-153`；`edu:homework:publish` → `API-149` / `API-150` / `API-151` / `API-152`；`edu:homework:record` → `API-154`。

`edu:homework:publish` 一个权限码覆盖新增、修改、发布、撤回、删除五个动作，不拆成五个权限码：五个动作同属「作业维护」，首发角色矩阵里五者的可见角色完全相同（校长 / 教务），拆开只增加配置面，不增加隔离能力。

`edu:homework:record` 单独成码、不并入 `edu:homework:publish`：登记与批改要给老师（`D-49`），而布置与删除只给校长 / 教务；并入会让老师同时获得删除作业的能力。

### 5.2 新增菜单行

| 菜单 id | 名称 | 父级 | 路径 | 组件 | 权限码 | 类型 | 排序 |
|---|---|---|---|---|---|---|---|
| `30143` | 课后作业 | `30110` 教务中心 | `/academic/homework` | `edu/homework/index` | `edu:homework:query` | 页面（type=2） | 22 |
| `30257` | 布置作业 | `30143` | — | — | `edu:homework:publish` | 按钮（type=3） | 1 |
| `30258` | 登记与批改 | `30143` | — | — | `edu:homework:record` | 按钮（type=3） | 2 |

菜单为全局表 `system_menu`，无 `tenant_id`；租户可见范围由套餐 `system_tenant_package.menu_ids` 裁剪。本设计不改套餐、不改 `TenantPackageServiceImpl`（`RISK-12`）。

### 5.3 班级详情页签的权限点复用

| 页签 | 权限点 | 编号 | 是否新增 |
|---|---|---|---|
| 基本信息 / 学员 | `edu:class:query` | `PERM-007` | 否 |
| 排课信息 | `edu:schedule:query` | `PERM-011` | 否 |
| 班级课表 | `edu:lesson:query` | `PERM-008` | 否 |
| 上课记录 | `edu:attendance:query` | `PERM-009` | 否 |
| 课后作业 | `edu:homework:query` | `PERM-079` | 是 |

按钮级复用：排课信息页签「去排课」跳转排课计划页，「查看名单」复用 `edu:attendance:query`（`PERM-009`），「修改」复用 `edu:lesson:update`（`PERM-047`），「删除」与「批量删除」复用 `edu:lesson:delete`（`PERM-046`），均不新增按钮权限；班级课表点击课次打开只读抽屉，不新增权限；上课记录「查看名单」复用 `edu:attendance:query`。

### 5.4 角色矩阵增量

| 权限码 | 校长 | 教务 | 老师 | 顾问 | 财务 |
|---|---|---|---|---|---|
| `edu:homework:query` | ✓ | ✓ | ✓ | — | — |
| `edu:homework:publish` | ✓ | ✓ | — | — | — |
| `edu:homework:record` | ✓ | ✓ | ✓ | — | — |

理由：老师需要查看作业内容并在课后登记谁交了、打多少分，但不该能布置或改动作业（`D-49`）；顾问与财务不接触作业。

数据范围：`edu:homework:query` 不加 `@DataPermission`，可见范围只到租户——老师能查看本租户全部作业（不限布置对象），不按「所带班级 / 授课范围」再做过滤。首发按此口径实现，PRD 同步写「老师可见租户内全部课后作业」，不承诺未实现的班级范围。

### 5.5 三处一致性自检

新增 3 个权限点必须同时出现在：① `docs/modules/cross/02-permissions.md`；② `docs/modules/cross/03-menu.md`；③ `docs/modules/cross/sql/V1__edu_menu_seed.sql`。三处的权限码、菜单 id、名称必须逐字一致，任一处缺失视为未定稿。本 PR 已同时改三处，校验命令见 PR 正文「How I Tested」。

## 6. 状态机

### 6.1 作业 `edu_homework.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 | 约束 |
|---|---|---|---|---|
| 0 | 草稿 | 1 | `API-151` 发布 | `due_time` 晚于当前时间 |
| 1 | 已发布 | 0 / 2 | `API-151` 撤回 / 截止任务（`D-45`） | 撤回无附加条件；到期要求 `due_time < 当前时间` |
| 2 | 已截止 | — | 终态 | 不可撤回、不可改、不可删 |

- 0 草稿可改（`API-150`）、可删（`API-152`）、可发布（`API-151`）。
- 1 已发布可撤回（`API-151` `status=0`），撤回后回草稿并清空 `publish_time`；未撤回时不可改、不可删。
- 2 已截止为终态：任何写操作返回 `HOMEWORK_STATUS_INVALID`；需要重发就新建一份作业。
- 读接口的展示口径：`status = 1 AND due_time < 当前时间` 时，响应 `status` 按 2 返回，即使截止任务尚未落库（`D-45`）。

### 6.2 作业记录 `edu_homework_record.status`

```mermaid
stateDiagram-v2
    [*] --> 未交0: 发布时按布置对象展开生成
    未交0 --> 已交1: API-154
    未交0 --> 已批改2: API-154
    已交1 --> 已批改2: API-154
    已交1 --> 未交0: API-154 退回
    已批改2 --> 已交1: API-154 取消批改
    已批改2 --> 未交0: API-154 退回
```

| 状态值 | 名称 | 可迁移到 | 触发动作 | 约束 |
|---|---|---|---|---|
| 0 | 未交 | 1 / 2 | `API-154` | `submit_time` 由服务端写入 |
| 1 | 已交 | 0 / 2 | `API-154` | 批改时 `score` 必填 |
| 2 | 已批改 | 0 / 1 | `API-154` | 退回时清空 `score` / `remark` |

作业已截止（`edu_homework.status = 2`）仍允许登记与批改；作业被逻辑删除时拒绝，返回 `HOMEWORK_NOT_EXISTS`（`D-49`）。

### 6.3 本期没有第三张状态机

作业记录只有 `0 / 1 / 2` 三态与双向迁移（§6.2），不存在审核、驳回、作废等环节；家长端在线提交（`OP-13`）上线时复用同一张 `edu_homework_record`，把 `status` 由 0 改为 1，不新增状态、不改表结构。

### 6.4 只读引用的状态机（本设计不改）

- `edu_lesson.status`：0 待上课 → 1 已上课 / 2 已取消 / 3 已停课；3 → 0 复课；1 撤销点名回 0（`05-schedule/design.md` §3.1）。
- `edu_class.status`：0 招生中 → 1 开课中 / 3 已取消；1 → 2 已结课（`04-class/design.md`）。
- `edu_reservation.status`：0 待确认 / 1 已确认 / 2 已取消 / 3 已上课 / 4 爽约 / 5 待审核（`14-reservation/design.md`）。

## 7. 配置项与默认值

### 7.1 新增配置项：0 项

不新增 `yudao.edu.*`（保持 11 项），不新增 `edu_tenant_config` 行（保持 28 项）。理由：作业模块的可变项只有「附件个数上限」，全平台统一为 5，没有按租户差异化的证据；等出现真实租户差异再走配置项变更单。

### 7.2 本设计引用到的既有配置

| 配置项 | 默认值 | 来源 | 本设计用途 |
|---|---|---|---|
| `yudao.edu.enabled` | `true` | `application.yaml` | 教育模块总开关 |
| `yudao.edu.export-max-rows` | `2000` | `application.yaml` | 作业列表导出上限 |
| `yudao.edu.tenant-expire-grace-days` | `7` | `application.yaml` | 到期只读判定 |
| `class.default-capacity` | `20` | `edu_tenant_config` | 课表容量兜底（`reserve_capacity = 0` 且班级容量为空时不出现，班级容量非空） |
| `lesson.conflict.mode` | `all_warn` | `edu_tenant_config` | 课表冲突标记展示 |
| `attendance.absent.deduct` | `true` | `edu_tenant_config` | 不影响本设计，上课记录只读 |

### 7.3 业务常量（写死在校验里，不做配置）

| 常量 | 值 | 位置 |
|---|---|---|
| 作业标题长度 | 1–100 | `EduHomeworkSaveReqVO` |
| 作业内容长度 | 0–2000 | `EduHomeworkSaveReqVO` |
| 布置对象条数 | 1–20，同一 `(targetType, targetId)` 不重复 | `EduHomeworkSaveReqVO` |
| 作业附件个数 | 0–5 | `EduHomeworkSaveReqVO` |
| 单个附件 URL 长度 | ≤200 | `EduHomeworkSaveReqVO` |
| `attach_urls` 串长度 | ≤1004（5×200 + 4 个分隔符），列宽 1100 | `EduHomeworkSaveReqVO` |
| 课表查询区间 | ≤62 天 | `EduLessonCalendarReqVO` |
| 分页 size 上限 | 100 | 各 `PageReqVO`（含 `API-153`） |
| 记录批量提交条数 | 1–100 | `EduHomeworkRecordSaveReqVO` |
| 批改分数 | 0.0–100.0，一位小数 | `EduHomeworkRecordItemVO` |
| 批改评语长度 | ≤255 | `EduHomeworkRecordItemVO` |

## 8. 非功能数字

### 8.1 单租户数据量（沿用 `cross/05-nfr.md` §2 口径）

| 对象 | 上限 | 推导 |
|---|---|---|
| 班级 | 2,000 | 5,000 在读 ÷ 20 人/班 |
| 单班排课计划 | 50 | 设计假设，不做硬限制 |
| 单班课次 | 2,000 | 一期 200 次 × 10 期 |
| 作业 | 首发 30,000；三年目标 200,000 | 首发：2,000 班 × 15 条；三年：2,000 班 × 单班累计 100 条 |
| 作业布置对象 | 首发 60,000；三年目标 400,000 | 作业条数 × 平均 2 个目标 |
| 作业记录 | 首发 1,200,000；三年目标 8,000,000 | 作业条数 × 平均 40 人（2 个目标 × 20 名在读） |

### 8.2 响应时间（P95 / P99）

压测前提：单租户作业 30,000 条（首发规模）。三年目标 200,000 条是容量上限，登记在 §8.1，不作为首发压测前提。

| 接口 | 数据量前提 | P95 | P99 |
|---|---|---|---|
| `API-146` 上课记录分页 | 单班 2,000 课次 | ≤500ms | ≤800ms |
| `API-147` 作业分页 | 单租户 30,000 条 | ≤500ms | ≤800ms |
| `API-148` 作业详情 | 单作业 | ≤200ms | ≤400ms |
| `API-149`–`API-152` 写接口 | 单租户 30,000 条 | ≤300ms | ≤600ms |
| `API-151` 发布展开 | 单次 ≤10,000 行插入（20 个目标 × 单目标 500 人上限） | ≤2s | ≤4s |
| `API-153` 作业名单分页 | 单作业 ≤10,000 行，每页 100 条 | ≤300ms | ≤600ms |
| `API-154` 名单批量保存 | 单次 ≤100 项 | ≤400ms | ≤800ms |
| `API-065` 班级课表 | 单次区间 62 天、单班 200 课次 | ≤500ms | ≤800ms |
| `API-077` 排课信息（计划段） | 单班 50 个计划 | ≤500ms | ≤800ms |
| `API-064` 该班课次列表 | 单班 2,000 课次、每页 20 条 | ≤400ms | ≤700ms |
| 批量删除 100 条课次 | 逐条调 `API-062`，单次上限 100 条 | ≤3s（整批） | ≤5s（整批） |

### 8.3 并发

- 混合读：50 VU × 10 分钟，错误率 < 0.1%，无 >0.5s 慢 SQL（`NFR-07`）。
- `API-151` 并发发布 / 撤回：同一作业并发发布只允许一次成功，第二次返回 `HOMEWORK_STATUS_INVALID`；发布与撤回并发时后到的一次因 `WHERE status = #{expected}` 不匹配而失败，不会出现「已发布但 `publish_time` 为空」的中间态。

### 8.4 查询纪律

- 列表接口一律「主表分页 + 一次批量取关联」，禁止 N+1：作业列表的布置对象、班级名、学员名、课次日期、布置人姓名各一次批量查询（合计 5 次，不随行数增长），附件数由 `attach_urls` 直接拆分、不查库；上课记录的人数与扣课一次聚合子查询。
- 老师姓名与操作人姓名统一走 `AdminUserApi#getUserMap` 一次批量取，不在 edu 模块内 JOIN `system_users`。

## 9. 禁止改动区

以下内容一行都不许改；确需改动须单独开票并写 ADR。

### 9.1 框架层

- `yudao-framework/**`（16 个 starter）
- `yudao-dependencies/pom.xml`
- 根 `pom.xml` 的 `<dependencyManagement>`

### 9.2 公共组件与既有模块

- `yudao-module-system/**`、`yudao-module-infra/**`
- `TenantServiceImpl`（租户开通主流程；本设计不碰，初始化走 `API-128` 与补偿任务）
- `TenantPackageServiceImpl`（`RISK-12`）
- `sql/mysql/ruoyi-vue-pro.sql`、`sql/mysql/quartz.sql`
- 本设计不改任何既有表结构：`edu_class`、`edu_class_student`、`edu_class_course`、`edu_lesson`、`edu_schedule_plan`、`edu_schedule_rule`、`edu_lesson_student`、`edu_reservation` 全部零改动

### 9.3 既有接口契约

- `/admin-api/system/**`、`/admin-api/infra/**` 的出入参、错误码、权限码不变
- `/system/auth/get-permission-info` 返回结构不变
- 本设计对 `API-064` / `API-065` / `API-077` / `API-079` 只做**加可选入参与加响应字段**，不改路径、不改方法、不改权限点、不改既有错误码；`API-064` 还作为作业列表「课次」筛选与布置弹窗「关联课次」下拉的数据源被前端消费（只读调用）
- 本设计对 `API-061` / `API-062` / `API-068` 只在设计稿里补错误码列，**路径、方法、权限点与既有语义一律不动**，`API-062` 仍允许删除 `status = 3 已停课` 的课次（`D-48`、`RISK-19`）

### 9.4 允许的接线

1. 根 `pom.xml` `<modules>` 增加 `<module>yudao-module-edu</module>`
2. `yudao-server/pom.xml` 增加 `yudao-module-edu` 依赖
3. `yudao-server/src/main/resources/application.yaml` 增加 `yudao.edu.*` 配置段（11 项，本设计不新增）

其余新增文件全部落在 `yudao-module-edu/**`。

## 10. 设计决策

每条格式：选了 A、不选 B、理由。

### `D-39` 班级详情改独立页

- **选了 A**：班级详情改为独立页（路由 `30191` `/edu/class/detail/:id`），六个页签。
- **不选 B**：继续用 `VbenModal w-[900px]` 弹窗承载六个页签。
- **理由**：六个页签里包含周/月课表与两个分页表格，900px 弹窗的内容区约 860px，课表七列放不下；弹窗内切换页签会丢失滚动位置与筛选状态；独立页可直接分享链接给同租户同事。`D-11`「详情页形态：A 抽屉」的适用范围收窄为「除班级详情外的其他详情页」，本页以本条为准。
- **裁决来源**：ALTA-21 票面「班级详情从弹窗改独立页」。

### `D-40` 作业首发只做布置侧

> 已于 2026-12-02 由 `D-49` 部分覆盖：「只做布置侧」不再成立——登记与批改纳入本期；「不做家长端在线提交、不做催交」继续有效。

- **选了 A**：只做布置侧——草稿、发布、撤回、修改、删除五项能力；不建作业-学员关联表，不做完成情况登记、批改打分与催交提醒。
- **不选 B**：首发同时做「布置 → 登记提交 → 批改」，并开放家长端在线提交。
- **理由**：家长端需要账号体系、消息通知与学员端附件上传三块配套，这三块在本项目都未落地；而「作业散在微信群、与课次无关联」这一核心痛点，只做布置侧即可消除。登记与批改依赖「作业-学员关联表」，一旦首发就建表，表结构会随家长端接入再改一次；推迟到家长端一并设计，`edu_homework` 现有列不需要变动。整体移入 `OP-13`。
- **裁决来源**：ALTA-21 票面 2026-12-02 二次裁决「布置作业要做；学员/家长提交、完成登记与批改本期不做」。

### `D-41` 班级课表复用 `API-065`，不新增课表接口

- **选了 A**：`API-065 GET /admin-api/edu/lesson/calendar` 的 `EduLessonCalendarReqVO` 增加可选 `classId`，传了就按班过滤，不传保持全校课表。
- **不选 B**：新增 `GET /admin-api/edu/class/timetable?classId=`。
- **理由**：课表数据只有一份（`edu_lesson`），新增接口等于把同一段查询与同一套 DTO 复制一遍，两个接口的字段和状态文案此后会各自漂移；`classId` 是可选过滤条件，不影响既有调用方。
- **裁决来源**：ALTA-21 票面「复用 05-schedule 课表组件与配色」「不新增重复接口」。

### `D-42` 班级上课记录新增独立接口 `API-146`

- **选了 A**：新增 `GET /admin-api/edu/class/lesson-record-page?classId=`，返回课次级汇总，权限复用 `edu:attendance:query`。
- **不选 B**：复用 `API-085 /lesson-student/student-page?studentId=` 在前端聚合，或把 `API-085` 改成同时支持 `classId`。
- **理由**：`API-085` 的返回粒度是「学员 × 课次」，按班级查会返回「学员数 × 课次数」行（单班 2,000 课次 × 20 人 = 40,000 行），前端聚合无法分页；把两个维度塞进一个接口会让 `PageResult` 的「一行是什么」变得不可解释。
- **裁决来源**：ALTA-21 票面「新增接口 `GET /admin-api/edu/class/lesson-record-page?classId=`」。

### `D-43` 上课记录只列已点名课次

- **选了 A**：只返回 `edu_lesson.status = 1 已上课` 的课次，按 `lesson_date DESC, start_time DESC, id DESC` 排序。
- **不选 B**：返回全部状态课次，由前端按状态筛选。
- **理由**：页签语义是「上课记录（结果层）」，未点名课次没有应到/实到/扣课数据，混进来会让每个未点名行都显示 0，读者无法区分「没人来」和「还没点名」。需要看未点名课次时走「班级课表」页签。
- **裁决来源**：ALTA-21 票面「只列已点名课次」。

### `D-44` 作业状态机与撤回

- **选了 A**：三态 `0 草稿 ↔ 1 已发布`（`API-151` 发布 / 撤回），`1 → 2 已截止`（`D-45`），`2` 为终态；撤回把 `1` 退回 `0` 并清空 `publish_time`，重新发布写新的发布时间；只有 `status = 0` 可改（`API-150`）、可删（`API-152`）。状态迁移一律用条件更新 `UPDATE ... WHERE id = ? AND status = ?`，按影响行数判定成败。
- **不选 B**：已发布不可撤回，要改只能新建一份。
- **不选 C**：已发布允许直接改内容与删除。
- **理由**：作业写完发现标题错字、截止时间填错是常态。B 之下已发布作业既不能改也不能删，现场只能再布置一份同名作业，重复作业会堆积在列表里且无法清理；C 会让已经看过的内容在事后悄然变化，同一份作业出现两个版本。A 的撤回是可逆的显式动作，撤回后回到可编辑草稿，不引入版本表。`2 已截止` 冻结，作为历史证据不可改、不可删。
- **裁决来源**：ALTA-21 票面「发布 / 撤回、修改、删除」。

### `D-45` 作业截止双判定

- **选了 A**：读接口在 `status = 1 AND due_time < 当前时间` 时按 `2 已截止` 返回；同时注册每日 00:10 的 `eduHomeworkAutoCloseJob`，逐租户把过期作业的 `status` 落库为 2。
- **不选 B**：只靠定时任务改状态。
- **理由**：定时任务依赖 `infra_job` 的配置数据，漏配、执行失败或新租户未注册任务时，过期作业会一直显示「已发布」，运营会以为还能继续布置；读时判定让展示正确性不依赖外部任务，落库只用于让 `status` 可被索引与统计。任务不改 `infra` 代码，只注册一条 `infra_job` 数据。
- **裁决来源**：本设计；对应 `RISK-18`。

### `D-46` 作业附件复用平台文件服务

- **选了 A**：附件走既有 `/admin-api/infra/file/upload` 与 `infra_file` 表，`edu_homework.attach_urls` 只存 URL 列表（逗号分隔，最多 5 个）；列表页的附件数按拆分后的长度计算。
- **不选 B**：新建 `edu_homework_file` 表，一行一个附件。
- **理由**：附件只按作业整体读取，没有「按文件查询、按文件统计、单独授权」的需求；新建表要新增 DO、Mapper、索引与清理逻辑，收益为零，还要在删除作业时级联处理。文件容量、类型白名单、访问路径由平台统一管理，`15-homework` 不重复实现。
- **裁决来源**：ALTA-21 票面「附件走平台已有文件上传，不自建存储表」。

### `D-47` 课次改删复用 05 既有接口，不新增接口与权限点

选了：列表 `API-064`（加可选 `classId` / 日期区间与三个聚合出参）、修改 `API-061`（只改时间/老师/教室时走 `API-068`）、删除 `API-062`，批量删除由前端逐条调用（单次 ≤100 条）。不选：新增 `/edu/class/lesson-*` 系列接口与专用权限码。理由：课次是 05 模块的实体，`API-061` / `API-062` / `API-068` 已实现同一套状态校验与冲突判定，新接口等于第二份课次写入口与第二套权限码，两处行为一旦漂移就无从判断哪边为准；逐条删除能逐行拿到错误码，前端可直接统计「删除 X 条、跳过 Y 条」。来源：ALTA-21 追加需求（Jonny 12-02）。

### `D-48` 已停课课次：前端置灰、服务端保持 `FR-05-13` 语义

选了：班级详情页对 `status = 3 已停课` 不提供删除入口，服务端 `API-062` 维持 `FR-05-13` 现状（`status ∈ {0,2,3}` 可删，仅 `1 已上课` 返回 `LESSON_HAS_ATTENDANCE`）。不选：把 `API-062` 收紧为「`3` 返回 `LESSON_STATUS_INVALID`」并同步改写 `FR-05-13` 的前置条件与验收点。理由：追加需求同时要求「停课不提供删除入口」与「不动 `FR-05-13` 现有流程语义」，二者互斥；遵守后者意味着不能改 05 的服务端契约，所以把「停课不要删」落成本页的产品策略。若 Jonny 要求后端硬拒，需另开票改 `FR-05-13`（`RISK-19`）。来源：ALTA-21 追加需求（Jonny 12-02）。

### `D-49` 作业恢复老师登记与批改，家长端提交仍不做

选了：恢复 `TBL-31 edu_homework_record`，新增 `API-153`（记录分页）与 `API-154`（记录批量保存），新增 `PERM-081 edu:homework:record`（按钮 `30258`）给校长 / 教务 / 老师；学员与家长在线提交继续不做（`OP-13`）。不选：维持「只做布置侧」（原 `D-40`），把登记与批改一并留到家长端上线后。理由：机构侧不登记完成情况，作业就只是一张公告，老师无法回答「谁没交」；而登记与批改只依赖管理端已有能力（名单、表单、批量保存），不依赖家长账号、消息通知与学员端上传三项未落地依赖，可以在本票交付。本决策覆盖 `D-40` 中「本模块只做布置侧」的部分，其余口径（不接家长端、不做催交）继续有效。来源：ALTA-21 追加需求（Jonny 12-02 13:29）。

### `D-50` 应交名单在发布时快照，统计分母取记录行数

选了：`API-151` 发布成功后，按布置对象展开学员（班级目标取 `edu_class_student.status = 1 在读`、指定学员取本人，多目标命中只留一行）批量插入 `status = 0` 的记录行，`INSERT ... SELECT ... WHERE NOT EXISTS` 幂等补齐、不删已有行；`应交` = 记录行数。不选：懒创建（打开名单抽屉时按当前在读补行）；也不选不建记录行、统计时 JOIN 班级在读人数。理由：懒创建让「应交人数」随打开抽屉的时间变化，从未打开过的作业统计为 0，列表页无法展示；JOIN 实时在读会让学员转班、退班后历史作业的应交人数跟着减少，与「这份作业当时布置给了谁」不符，还会出现「已交 15 / 应交 12」的倒挂。快照口径让前端展示与后端统计同源，撤回后重发只补缺失行、不重置已有登记与批改结果。代价是名单与班级实时在读会有偏差，登记为 `RISK-20`。来源：ALTA-21 追加需求（Jonny 12-02 13:29）。

### `D-51` 班级页签汇总复用 `API-147`，不新增汇总接口

选了：扩 `API-147` 出参为 `EduHomeworkPageRespVO{list, total, summary}`，`summary` 在一次请求内聚合该班全部作业份数与三项人次，`classId` 为空时为 `null`。不选：新增 `GET /admin-api/edu/homework/class-summary?classId=`；也不选前端按当页 20 条累加。理由：本票约束是「只新增两个接口」（`API-153` / `API-154`），新增汇总接口会变成第三个；前端累加只能覆盖当前页，翻页后汇总数变化，跨页必然算错。复用列表接口不新增往返、不新增权限点，教务中心全量列表（`classId` 为空）不渲染汇总条。来源：ALTA-21 追加需求（Jonny 12-02）。

### `D-52` 作业与班级解耦，布置对象存 `TBL-32`

- **选了 A**：新增 `TBL-32 edu_homework_target` 作为布置对象的唯一真相，`edu_homework` 删除 `class_id` 与 `idx_tenant_class_publish`；一份作业可布置给 1–20 个班级或 1–20 名指定学员（本期不混选），按班级取作业一律走目标表 `EXISTS`。
- **不选 B**：保留 `class_id` 并改为可空（主班语义），多班级另存关联表。
- **理由**：B 会让「作业属于哪个班」出现两个真相——发给 A、B 两班时 `class_id` 写谁都是错，任何按班级统计、按班级取数的代码都要额外判断「主班 + 关联表」，长期必然有一处漏判。A 只留目标表一处真相，班级页签与列表筛选共用同一个 `EXISTS` 子句，`lesson_id` 的合法性也以「属于某个班级目标」判定；代价是删一列、多一张表与一次差量对齐写入（`RISK-21`）。
- **裁决来源**：Jonny 2026-12-03 终裁「作业与班级解耦（方案 B）」。

## 11. 风险

### `RISK-16` 接口编号上限被记错导致撞号

- **风险**：既有 docs 中 `API-079` 被 04 转班与 06 `/lesson-student/list-by-lesson` 同时占用；若后续票按「顺延到 API-079」起编，会直接撞号并覆盖既有契约。
- **事实**：仓库内 API 编号实际最大值为 `API-145`（`11-setting/design.md` 的 `/holiday/*`）；`cross/README.md` 原文写 `API-001 – API-145`。
- **缓解**：本设计新接口从 `API-146` 起编；`cross/README.md` 的编号范围更新为 `API-146`–`API-152` 已占用；PR 正文贴 `grep` 结果作为证据。
- **验证方式**：`grep -rhoE "API-[0-9]{3}" docs/ | sort -u | tail -1` 输出 `API-152`；`grep -rn "API-146" docs/` 只命中本设计与本次登记的三处模块文档。

### `RISK-17` 作业关联的课次失效

- **风险**：作业创建后，关联课次被取消（`edu_lesson.status = 2`）或逻辑删除；若实现按课次 JOIN 作业主表，已布置的作业会从列表里消失。
- **缓解**：`edu_homework.lesson_id` 不做外键、不做级联；列表与详情按 `lessonId` 集合批量查 `edu_lesson`（`deleted = 0`），查不到时「关联课次」列显示 `—`，作业行照常返回；编辑回显时课次下拉回填为空，用户可改选别的课次。
- **验证方式**：统一验证阶段把关联课次逻辑删除后打开列表与详情，作业仍在、课次列显示 `—`、作业状态不变。

### `RISK-18` 截止任务漏配导致状态不落库

- **风险**：`D-45` 的定时任务依赖 `infra_job` 数据配置，部署时漏配会让 `edu_homework.status` 长期停在 1。
- **缓解**：读接口按 `due_time` 兜底（`D-45`），展示不受影响；`idx_tenant_status_due` 让任务扫描代价可控；发布单把「注册 `eduHomeworkAutoCloseJob`」列为检查项。
- **验证方式**：AC-21-10 覆盖「不启动任务时，过期作业在列表与详情中显示为已截止」。

### `RISK-19` 停课课次删除口径前后端不一致

`D-48` 让前端置灰、服务端保持允许，若有人直接调 `API-062` 仍可删除停课课次，运营在 05 课表页也仍可删除。缓解：`FR-05-13` 与 `12.4` 两处都写明差异，验收结论里记录「直接调接口删除 `status = 3` 仍成功（预期）」。若 Jonny 要求后端硬拒，需另开票改 `FR-05-13` 前置条件与 `API-062` 错误码。

### `RISK-20` 应交名单与班级实时在读不一致

`D-50` 的应交名单固定在发布时刻：发布后转班、退班、休学的学员仍在名单内，新入班学员不在名单内且无法登记。缓解：名单抽屉对已不在读的学员标注「已退班」灰字，仍允许登记与批改（保留历史）；不提供「同步名单」按钮——补名单涉及新增行、删行与已交数据迁移，属独立能力，另开票；发布前若已知名单变动，用「撤回为草稿 → 重新发布」补齐新入班学员（已登记数据保留）。验证方式：`AC-15-11`（发布后生成名单与统计）与 `AC-15-14`（学员退班后 `inClass = false`、姓名后显示「已退班」灰字、仍可登记）。

### `RISK-21` 布置对象全量覆盖触发唯一键冲突

`uk_tenant_homework_target` 含 `deleted` 列；若修改作业时按「先逻辑删旧行、再无条件插新行」实现，同一目标第二次被移除会出现两行 `deleted = b'1'` 的同键行，保存直接失败（Duplicate entry）。缓解：覆盖按差量对齐——交集不动；缺失且从无行 `INSERT`；存在 `deleted = b'1'` 的行就地复活（`UPDATE deleted = b'0'`）；多余行置 `deleted = b'1'`。同一 `(homework_id, target_type, target_id)` 最多一行 `deleted = b'0'` 与一行 `deleted = b'1'`。验证方式：对同一草稿连续执行「删 A → 加 A → 删 A」，三次保存均成功，`edu_homework_target` 中 A 只有一行且 `deleted = b'1'`。

## 12. 页面结构（六页签草图与按钮分布）

画布 1440px，侧边栏 224px，内容区 1216px（`cross/12-ui-style.md` §7）。详情页外层为 `Page`，头部为 `Descriptions` 摘要 + `Tabs`。全部禁止 `a-table`。

### 12.1 页面骨架

```
┌─ Page ────────────────────────────────────────────────────────────────┐
│ 高一数学 A 班   招生中            [编辑] [结课] [返回列表]            │
│ 班主任：张老师  教室：A101  容量：20/24  课程：数学、物理              │
├─ Tabs ────────────────────────────────────────────────────────────────┤
│ 基本信息 │ 学员 │ 排课信息 │ 班级课表 │ 上课记录 │ 课后作业            │
├───────────────────────────────────────────────────────────────────────┤
│  (激活页签内容区，宽 1216px)                                           │
└───────────────────────────────────────────────────────────────────────┘
```

头部按钮分布：

| 按钮 | 位置 | 权限码 | 动作 |
|---|---|---|---|
| 编辑 | 头部右侧第 1 个 | `edu:class:update` | 打开 `VbenModal w-[900px]` 编辑弹窗 |
| 结课 | 头部右侧第 2 个 | `edu:class:update` | 二次确认（`w-[480px]`）后置 `status = 2` |
| 返回列表 | 头部右侧第 3 个 | `edu:class:query` | 回 `/academic/class` |

### 12.2 页签 1 基本信息

`Descriptions` 两列，`labelWidth: 100`。字段：班级名称、状态、班主任、教室、容量、课程集合（多门用「、」连接）、每次扣课时、每次授课课时、单次上课分钟、开课人数下限、请假扣课模式、未到扣课、允许在线选班、可超额、创建时间。

无按钮。

### 12.3 页签 2 学员

`useVbenVxeGrid`，列：姓名、手机号、消费课程、入班原因、入班日期、状态、操作。

| 行内按钮 | 位置 | 权限码 |
|---|---|---|
| 转班 | `actions` 第 1 个 | `edu:class:update` |
| 退班 | `actions` 第 2 个 | `edu:class:update` |

操作列 `fixed: 'right'`，宽 220px（沿用 `04-class/ui/班级管理-列表.md`）。

### 12.4 页签 3 排课信息

页签分两段，上下排列：**① 排课计划（规则层，只读）**、**② 该班课次（结果层，可改可删）**。

段 ①：`useVbenVxeGrid`，数据源 `API-077?classId=`。列：计划名称、课程、星期时段、生效起止、每课次扣课时、教师·教室、状态、已生成课次数，**无行内操作列**。空态 `该班还没有排课计划` + 主按钮「去排课」跳 `/academic/schedule-plan?classId={id}`（`edu:schedule:create`）。段 ① 的写操作全部跳排课计划页（`API-073` / `API-074` / `API-078`），本段只读。

段 ②：`useVbenVxeGrid` + `checkboxConfig.reserve = true`（跨页保留勾选），数据源 `API-064?classId=`。列：日期、时间、课程、老师、教室、状态、应到/已约（`expectedCount` / `reservedCount`）。空态 `该班还没有课次` + 次按钮「去排课」。

| 按钮 | 位置 | 权限码 | 可用状态 | 动作 |
|---|---|---|---|---|
| 批量删除 | 段 ② 右上角 | `edu:lesson:delete`（`PERM-046`） | 勾选 ≥1 条 | 确认框提示「将删除 N 条，其中 M 条已点名、K 条已停课将被跳过」，逐条调 `API-062`，单次 ≤100 条，完成后提示「已删除 X 条，跳过 Y 条（已点名 Z / 已停课 W）」 |
| 查看名单 | 行内第 1 个 | `edu:attendance:query`（`PERM-009`） | 全部状态 | 打开点名名单抽屉（`VbenDrawer` 720px，与 12.6 同一个组件），调 `API-079?lessonId=` |
| 修改 | 行内第 2 个 | `edu:lesson:update`（`PERM-047`） | 仅 `status = 0` | 课次编辑弹窗；保存走 `API-061`，只改时间/老师/教室时走 `API-068`（含 `confirmConflict`） |
| 删除 | 行内第 3 个（最右、危险色） | `edu:lesson:delete`（`PERM-046`） | 仅 `status ∈ {0,2}` | `confirm()` 后调 `API-062`；返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003 时提示「课次已点名，不能删除」 |

`status = 1` 的「修改」「删除」置灰并提示「已点名上课，不能修改或删除」；`status = 3` 的「修改」提示「请先复课再修改」，「删除」置灰提示「停课可复课，删除后无法恢复」（前端策略，服务端 `API-062` 仍允许删除停课课次，见 `D-48` / `RISK-19`）。不提供「强制删除已点名课次」入口。

### 12.5 页签 4 班级课表

自绘周/月视图（`cross/12-ui-style.md` 已登记例外），复用 `05-schedule/ui/排课管理-课表.md` 的时间轴网格与配色。工具条：`[上一周/下一周] [今天] [周|月切换]`，右侧图例「待上课 / 已点名 / 已取消 / 已停课」。

每格（课次卡片）：

```
09:00-10:30  数学        张老师  A101
             已约 8/20   待上课
```

点击卡片打开课次详情抽屉（复用 05 模块 `FR-05-00` 口径），抽屉内不提供编辑入口；需要编辑时跳 `/academic/lesson`。

数据源 `API-065?classId=&dateFrom=&dateTo=`。空态：`emptyText = '本周没有课次'`。

### 12.6 页签 5 上课记录

`useVbenVxeGrid`，数据源 `API-146`。列：日期、时间、课程、老师、应到、实到、缺勤、请假、扣课合计、点名时间、点名人、操作。

| 行内按钮 | 位置 | 权限码 | 动作 |
|---|---|---|---|
| 查看名单 | `actions` 第 1 个 | `edu:attendance:query` | 打开右侧抽屉 `w-[720px]` |

抽屉内容：`useVbenVxeGrid` 只读，列：学员、签到状态、实扣课时、消费课程、点名时间。数据源 `API-079?lessonId=`。

顶部筛选：日期区间（`useVbenForm`，`layout: 'horizontal'`，`labelWidth: 100`）。

空态：`emptyText = '该班还没有已点名的课次'`，无主按钮。

### 12.7 页签 6 课后作业

`useVbenVxeGrid`，数据源 `API-147?classId=`（`classId` 语义 = 布置对象包含本班）。列：标题、关联课次、发布时间、截止时间、状态、应交/已交/已批改、附件数、布置人、操作；页签顶部固定提示「仅显示布置给本班的作业」。页签顶部显示 `API-147` 返回的 `summary`：`本班作业 N 份 · 累计应交 X 人次 · 已交 Y · 已批改 Z`（`D-51`）。

| 行内按钮 | 位置 | 权限码 | 动作 |
|---|---|---|---|
| 查看 | `actions` 第 1 个 | `edu:homework:query` | 打开作业详情抽屉 `w-[720px]`，纯只读，调 `API-148` |
| 查看名单 | `actions` 第 2 个 | `edu:homework:query` | 非草稿显示；打开名单与批改抽屉 `w-[720px]`，数据源 `API-153`，保存调 `API-154`；无 `edu:homework:record` 时抽屉只读 |
| 编辑 | `actions` 第 3 个 | `edu:homework:publish` | 仅草稿显示；`VbenModal w-[720px]`，调 `API-150` |
| 发布 | `drop-down-actions` | `edu:homework:publish` | 仅草稿显示；二次确认后调 `API-151`（`status = 1`） |
| 撤回 | `drop-down-actions` | `edu:homework:publish` | 仅已发布显示；二次确认后调 `API-151`（`status = 0`） |
| 删除 | `drop-down-actions` | `edu:homework:publish` | 仅草稿显示；二次确认后调 `API-152` |
| 批量选择 / 保存 | 名单抽屉底部 | `edu:homework:record` | 「批量选择」勾选当前页全部行；「保存」一次提交 ≤100 项，调 `API-154` |

页签右上角「布置作业」主按钮，权限 `edu:homework:publish`，打开 `VbenModal w-[720px]`（`API-149`），布置对象预置当前班（1 个，可增删改）。

空态：`emptyText = '该班还没有作业'`，主按钮「布置作业」。

### 12.8 作业列表页（教务中心 → 课后作业）

`Page` + `Card` + `useVbenVxeGrid`，数据源 `API-147`（不带 `classId`）。筛选：班级（语义 = 布置对象包含该班级）、状态、标题、发布时间区间（`useGridFormSchema()`）。列与行内按钮同 §12.7，另「查看」抽屉内展示 `targets` 全部目标名称。

### 12.9 布置作业弹窗

`useVbenModal({ destroyOnClose: true })`，宽 720px，`useVbenForm`（`layout: 'horizontal'`，`labelWidth: 100`，`wrapperClass: 'grid-cols-2'`）。

字段：布置对象（分段选择器 `[班级] [指定学员]` + 多选，必填 1–20 项，两种模式不混选；详情页内预置当前班、可改）、关联课次（仅班级目标恰好 1 个时可用，否则置灰）、标题、截止时间、内容（`grid-cols-2` 跨两列，`component: 'InputTextArea'`，`rows: 4`）、附件（`component: 'Upload'`，`maxCount: 5`，走 `infra_file`）。

底部按钮：取消、保存草稿、保存并发布。三个按钮的权限码均为 `edu:homework:publish`。

## 13. 交付边界与后续票

### 13.1 本设计交付

- 本文件（架构设计）
- `docs/modules/15-homework/`（README、prd、design、sql/ddl.sql、ui 两页）
- `docs/modules/04-class/ui/班级管理-详情页.md`（六页签草图）
- `docs/modules/04-class/design.md` 增补 `API-146` 与详情页口径
- `docs/modules/05-schedule/design.md` 增补「班级课表复用口径」
- `docs/modules/06-attendance/design.md` 增补 `API-146` 对照行
- `docs/modules/cross/` 登记：`02-permissions.md`（`PERM-079`–`PERM-081`）、`03-menu.md`（`30143` / `30257` / `30258`）、`04-errors.md`（3 条）、`06-acceptance.md`（`AC-15-01`–`AC-15-17`）、`07-decisions.md`（`D-39`–`D-52`）、`08-risks.md`（`RISK-16`–`RISK-21`）、`09-open-questions.md`（`OP-13`）、`README.md`、`sql/V1__edu_menu_seed.sql`
- `docs/modules/MIGRATION-NOTES.md` 增补 M23、M24、M25、M26

### 13.2 本设计不做

- 不写 `src/`、不建表、不执行任何 SQL（`ddl.sql` 只是文本）
- 不做 `15-homework` 的后端实现与前端页面（拆票后进 `impl_backend` / `impl_frontend`）
- 不做家长端 / 学员端作业在线提交与催交提醒（`OP-13`，另开票）；老师侧登记与批改在本设计内（`D-49`）
- 不修复 `API-079` 的历史双占用（`RISK-16`，另开票）
- 不改任何既有表结构、不改套餐、不改 `TenantPackageServiceImpl`

## 14. 验收对照

| 验收点 | 本设计的落点 |
|---|---|
| 班级详情 6 页签全部有草图与按钮分布表 | §12.1–§12.9 |
| 作业 3 个权限点在总表 / 菜单表 / 种子三处一致 | §5.1、§5.2、§5.5，PR 正文附 `grep` 输出 |
| 上课记录接口与 `API-085` 差异写明 | §2.10 |
| 所有新增编号不撞号 | §0.3、`RISK-16`，PR 正文附 `grep` 输出 |
| 接口契约六要素齐全 | §2.1–§2.9 每张表含路径 / 方法 / 入参 / 出参 / 错误码 / 权限点 |
| 每张表含字段 / 类型 / 可空 / 默认值 / 索引 / 租户字段 | §3.1（`TBL-30`）、`docs/modules/15-homework/design.md` §1（`TBL-31`） |
| 多租户口径「一个校区 = 一个租户」 | §4.1 |
| 每条决策写「选 A、不选 B、理由」 | §10 |
| 排课信息页签课次段可改可删、已点名拦截 | §2.9、§12.4，AC-04-20 / AC-04-21 / AC-04-22 |
| 停课课次删除口径的前后端差异已登记 | §9.3、§10 `D-48`、§11 `RISK-19` |
| 作业登记与批改的接口 / 表 / 权限点 / 状态机 / 统计口径 | §2.8、§2.9、§6.2、§10 `D-49`–`D-51`、§12.7 |
| 作业与班级解耦：布置对象唯一真相、多班级 / 指定学员、按班级取作业 | §2.2–§2.5、§3.1.1、`D-52`、`RISK-21`、`AC-15-15`–`AC-15-17` |
| 应交名单漂移风险已登记 | §11 `RISK-20` |
| 禁模糊词 | 全文自检 |

## 15. 自检记录

| 检查项 | 结果 |
|---|---|
| 全文检索模糊词（清单见本票 design 步骤指令） | 0 命中（命中行只有本行自身，命令与输出见 PR 正文） |
| 编号连续性 | `API-146`–`API-154` 连续 9 个；`TBL-30`–`TBL-32` 连续 3 个；`PERM-079`–`PERM-081` 连续 3 个；`D-39`–`D-52` 连续 14 个；`RISK-16`–`RISK-21` 连续 6 个 |
| 既有编号不重复 | `grep -rhoE "API-[0-9]{3}" docs/` 最大值 `API-154`，`API-146`–`API-154` 在本次新增前 0 命中 |
| UI 草图禁 `a-table` | `grep -rn "a-table" docs/modules/04-class/ui docs/modules/15-homework/ui` 为空 |