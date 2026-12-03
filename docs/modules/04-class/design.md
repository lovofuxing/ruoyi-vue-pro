# 04 班级与分班 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。
> 本版口径（D-37）：**取消主课程**。班级的课程全部落 `edu_class_course`，随基本信息一次提交；班级课程集合即该班可排课的课程范围。

## 1. 表设计

### TBL-07 `edu_class`

- 说明：班级
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ClassDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | 班级名称 |
| `teacher_id` | `bigint` | YES | `NULL` | 班主任/授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `capacity` | `int` | NO | `20` | 容量 |
| `deduct_lessons` | `decimal(4,1)` | NO | `0.0` | 每次扣减课时；0 = 取课程 dec_lessons |
| `teach_lessons` | `decimal(4,1)` | NO | `0.0` | 每次授课课时（课酬结算口径）；0 = 取课程 |
| `lesson_minutes` | `int` | NO | `0` | 单次上课时长（分钟）；0 = 取课程 |
| `min_open_students` | `int` | NO | `0` | 开课人数下限；0 = 不限制 |
| `leave_deduct_mode` | `tinyint` | NO | `0` | 请假扣课时：0 不扣 1 扣 2 部分免扣（免扣比例取课程） |
| `absent_deduct` | `bit(1)` | NO | `b'1'` | 未到是否扣课时：1 扣 0 不扣 |
| `allow_online_select` | `bit(1)` | NO | `b'0'` | 该班是否允许被约/被选：1 允许 0 不允许（后台代选与将来家长端同一判定，D-33） |
| `capacity_overflow` | `tinyint` | NO | `0` | 超额限制：0 不可超额 1 可超额（超额比例取课程） |
| `status` | `tinyint` | NO | `0` | 状态：0招生中 1开课中 2已结课 3已取消 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_status` | `tenant_id`, `status` |

本票删除：`course_id` 列与普通索引 `idx_tenant_course(tenant_id, course_id)`。理由见 D-37：班级的课程口径只能有一处，不能既存 `edu_class.course_id` 又存 `edu_class_course`。

### TBL-08 `edu_class_student`

- 说明：班级学员
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ClassStudentDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `consume_course_id` | `bigint` | NO | `0` | 默认消费课程：点名按此课程扣课 |
| `reason` | `tinyint` | NO | `1` | 入班原因：1报名 2补课 3试听 4转班 |
| `join_date` | `date` | NO | `NULL` | 入班日期 |
| `quit_date` | `date` | YES | `NULL` | 退班/转班日期 |
| `status` | `tinyint` | NO | `1` | 状态：1在读 2已转出 3已退班 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_class_student` | `tenant_id`, `class_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |

本票不新增列；`consume_course_id` 的默认值来源改变（见 §2.2），列定义不变。

### TBL-26 `edu_class_course`

- 说明：班级课程（班级课程集合的唯一事实来源）
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ClassCourseDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 该班该课程的每次扣课数；0 = 取课程 `dec_lessons` |
| `sort` | `int` | NO | `0` | 排序（列表与下拉的展示顺序，按提交数组下标回填） |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_class_course` | `tenant_id`, `class_id`, `course_id` |
| 普通 | `idx_tenant_course` | `tenant_id`, `course_id` |

本票删除：`is_primary` 列。保留 `dec_lessons`（每课次扣课数覆盖，列名沿用既有 `dec_lessons`，不改为 `deduct_lessons`）与 `sort`。
一个班级的 `edu_class_course` 行数 ≥ 1，由 `API-048` / `API-049` 在同一事务维护（D-37）。

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-048 | POST | `/admin-api/edu/class/create` | `edu:class:create` | EduClassSaveReqVO（含 `courseIds`、`courses`） | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；`COURSE_NOT_EXISTS` 1_003_004_000；`COURSE_DISABLED` 1_003_004_002；`CLASS_COURSE_DUPLICATE` 1_003_005_005；`TEACHER_NOT_EXISTS` 1_003_013_000 | 班级新增：同一事务写 TBL-07 + TBL-26 |
| API-049 | PUT | `/admin-api/edu/class/update` | `edu:class:update` | EduClassSaveReqVO（含 `courseIds`、`courses`） | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_STATUS_INVALID` 1_003_005_004；`EDU_PARAM_ERROR` 1_003_000_000；`COURSE_NOT_EXISTS` 1_003_004_000；`COURSE_DISABLED` 1_003_004_002；`CLASS_COURSE_DUPLICATE` 1_003_005_005；`TEACHER_NOT_EXISTS` 1_003_013_000 | 班级修改：同一事务写 TBL-07 + 全量覆盖 TBL-26 |
| API-050 | DELETE | `/admin-api/edu/class/delete?id=` | `edu:class:delete` | id: Long | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000 | 班级删除 |
| API-051 | GET | `/admin-api/edu/class/get?id=` | `edu:class:query` | id: Long | EduClassRespVO（含 `courses`） | `CLASS_NOT_EXISTS` 1_003_005_000 | 班级查询详情 |
| API-052 | GET | `/admin-api/edu/class/page` | `edu:class:query` | EduClassPageReqVO（`courseId` 为「课程集合包含该课程」筛选） | PageResult\<EduClassRespVO\>（每行含 `courses`） | `EDU_PARAM_ERROR` 1_003_000_000 | 班级分页查询 |
| API-053 | GET | `/admin-api/edu/class/simple-list` | `edu:class:query` | EduClassSimpleReqVO（可空） | List\<EduClassSimpleRespVO\> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 班级下拉列表 |
| API-054 | GET | `/admin-api/edu/class/student-page?classId=` | `edu:class:query` | EduClassStudentPageReqVO | PageResult\<EduClassStudentRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 | 班级学员分页 |
| API-055 | POST | `/admin-api/edu/class/add-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_FULL` 1_003_005_002；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`CLASS_COURSE_NOT_ENROLLED` 1_003_005_007；`EDU_PARAM_ERROR` 1_003_000_000 | 单人入班（报名 / 补课 / 试听） |
| API-056 | PUT | `/admin-api/edu/class/remove-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_STUDENT_NOT_EXISTS` 1_003_005_003；`EDU_PARAM_ERROR` 1_003_000_000 | 移出 / 退班 |
| API-057 | POST | `/admin-api/edu/class/add-students` | `edu:class:update` | EduClassStudentBatchReqVO | EduClassStudentBatchRespVO | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_FULL` 1_003_005_002；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`CLASS_COURSE_NOT_ENROLLED` 1_003_005_007；`EDU_PARAM_ERROR` 1_003_000_000 | 批量入班（整批逐行校验，失败行进失败明细） |
| API-058 | GET | `/admin-api/edu/class/course-list?classId=` | `edu:class:query` | classId: Long | List\<EduClassCourseRespVO\> | `CLASS_NOT_EXISTS` 1_003_005_000 | 班级课程集合（详情展示与排课弹窗的课程下拉数据源） |
| API-079 | POST | `/admin-api/edu/class/transfer-student` | `edu:class:update` | EduClassStudentTransferReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_STUDENT_NOT_EXISTS` 1_003_005_003；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`CLASS_FULL` 1_003_005_002；`CLASS_COURSE_NOT_ENROLLED` 1_003_005_007；`EDU_PARAM_ERROR` 1_003_000_000 | 转班：同一事务写两条 TBL-08，`consume_course_id` 前后不变（D-38） |
| API-146 | GET | `/admin-api/edu/class/lesson-record-page?classId=` | `edu:attendance:query` | EduClassLessonRecordPageReqVO（`classId` 必填、`pageNo`/`pageSize`、`dateFrom`/`dateTo` 可空） | PageResult\<EduClassLessonRecordRespVO\> | `CLASS_NOT_EXISTS` 1_003_005_000；`EDU_PARAM_ERROR` 1_003_000_000 | 班级上课记录：只返回 `edu_lesson.status = 1 已上课` 的课次，按课次聚合应到/实到/缺勤/请假/扣课合计（`D-42`、`D-43`；与 `API-085` 的逐条差异见 `docs/architecture/ALTA-21-class-detail/README.md` §2.10） |

**API-059 `/admin-api/edu/class/update-courses` 已作废**（D-37）：班级没有独立的「关联课程」页签，课程随 `API-048` / `API-049` 提交；该接口从接口总表中整行删除，编号 `API-059` 留空作废，不再复用、不转给其他接口。

**详情页形态（D-39）**：班级详情从 900px 弹窗改为独立路由页 `/edu/class/detail/:id`（复用既有隐藏菜单 `30191`，不新增菜单行），含基本信息 / 学员 / 排课信息 / 班级课表 / 上课记录 / 课后作业 6 个页签；新增/编辑仍走 `API-048` / `API-049` 弹窗。页面草图见 `ui/班级管理-详情页.md`；`D-39` 只覆盖班级详情一页，`D-11` 对其余模块继续有效。

**排课信息页签的课次段（D-47 / D-48，ALTA-21 追加）**：页签第二段列该班课次并支持行内修改、删除与批量删除，**全部复用 05 模块接口，不新增接口、不新增权限点**：

| 动作 | 接口 | 权限点 | 允许的课次状态 |
|---|---|---|---|
| 课次列表 | `API-064 GET /admin-api/edu/lesson/page?classId=`（`EduLessonPageReqVO` 加可选 `classId` / `lessonDateFrom` / `lessonDateTo`；`EduLessonRespVO` 加 `expectedCount` / `capacity` / `reservedCount`） | `edu:lesson:query`（PERM-008） | 全部状态 |
| 修改 | `API-061 PUT /admin-api/edu/lesson/update`；只改时间/老师/教室时走 `API-068 PUT /admin-api/edu/lesson/reschedule` | `edu:lesson:update`（PERM-047） | 仅 `0 待上课`；`1` 返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003；`2` / `3` 返回 `LESSON_STATUS_INVALID` 1_003_006_004 |
| 删除 | `API-062 DELETE /admin-api/edu/lesson/delete?id=`（批量删除由前端逐条调用，单次 ≤100 条） | `edu:lesson:delete`（PERM-046） | `0` / `2` / `3` 可删；`1` 返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003 |
| 查看名单 | 06 模块 `API-079 GET /admin-api/edu/lesson-student/list-by-lesson?lessonId=` | `edu:attendance:query`（PERM-009） | 全部状态 |

口径见 `05-schedule/design.md` §2.2；`status = 3 已停课` 的前端置灰与 `API-062` 服务端语义差异登记 `D-48`。

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

### 2.1 本票变化的入参与出参

`EduClassSaveReqVO`（API-048 / API-049）

| 字段 | 类型 | 必填 | 校验 | 说明 |
|---|---|---|---|---|
| `id` | `Long` | 仅编辑 | — | 编辑时必传 |
| `name` | `String` | 是 | 1–100 字符 | 班级名称 |
| `teacherId` | `Long` | 否 | 传了必须存在且启用 | `TEACHER_NOT_EXISTS` 1_003_013_000 |
| `classroom` | `String` | 否 | ≤ 50 字符 | 教室 |
| `capacity` | `Integer` | 是 | 1–500 | 缺省取 `class.default-capacity` |
| `courseIds` | `Long[]` | **是** | 1–50 个、元素非空、数组内去重；每门课程存在且启用 | 班级课程集合 |
| `courses` | `EduClassCourseSettingVO[]` | 否 | 元素 `courseId` 必须属于 `courseIds`；`decLessons` 0–99.9；`sort` 0–999 | 未出现在本数组的课程按 `courseIds` 下标回填 `sort`、`decLessons = 0` |
| 教学参数 8 项 | — | 否 | `lesson_minutes` 30–300；`min_open_students` 0–500；`leave_deduct_mode` 0/1/2 | 见 PRD FR-04-09 |

`EduClassCourseSettingVO`

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `courseId` | `Long` | 是 | 课程编号，必须在 `courseIds` 内 |
| `decLessons` | `BigDecimal` | 否 | 该班该课程每次扣课数，0 = 取课程 `dec_lessons` |
| `sort` | `Integer` | 否 | 展示顺序 |

`EduClassRespVO`：删除 `courseId` 字段（TBL-07 已无该列），新增 `courses: List<EduClassCourseRespVO>`（`courseId`、`courseName`、`decLessons`、`sort`），按 `sort` 升序返回。

`EduClassStudentReqVO`（API-055）

| 字段 | 类型 | 必填 | 校验 | 说明 |
|---|---|---|---|---|
| `classId` | `Long` | 是 | 班级存在且 `status ∈ {0,1}` | — |
| `studentId` | `Long` | 是 | 学员存在且未删除 | — |
| `consumeCourseId` | `Long` | **是** | `reason ∈ {1,2,4}` 时必须落在「学员已报名课程」内（补课口径下不要求在该班课程集合内）；`reason = 3 试听` 同样必填，但不做报名校验（§2.2） | 点名按此扣课，为空无法落账，故结构上恒必填 |
| `reason` | `Integer` | 是 | 1 报名 / 2 补课 / 3 试听 | 转班不走本接口，见 API-079 |
| `joinDate` | `LocalDate` | 否 | 缺省 = 当天 | — |

`EduClassStudentTransferReqVO`（API-079）：只接受 `sourceClassId`、`studentId`、`targetClassId` 三个字段，**不接受任何课程字段**（D-38）。

### 2.2 入班校验与默认消费课程

| `reason` | 校验 | 不通过 | 容量 |
|---|---|---|---|
| `1 报名` | 学员已报名该班课程集合中的至少 1 门 | `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007 | 占容量 |
| `2 补课` | 学员已报名 `consumeCourseId` 这门课；该课程**不要求**在班级课程集合内 | `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007 | 不占容量 |
| `3 试听` | 不校验报名课程 | — | 不占容量 |
| `4 转班` | 目标班课程集合必须包含原班 `consume_course_id`；学员已报名该课程 | `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007 | 占容量 |

「已报名」的判定（两个来源取并集，缺一不可漏）：

1. `09-account`：该 `(student_id, course_id)` 存在未删除、未冻结的课时账户（`edu_student_course` 行存在即可，不要求余额 > 0）。
2. `08-order`：该学员存在含该课程明细的已支付订单（`edu_order.status = 已收款/已完成`）。

`consume_course_id` 默认值来源（本票改变）：原取 `edu_class.course_id`；现取「学员已报名课程 ∩ 班级课程集合」的第一门（按 `edu_class_course.sort` 升序）。
交集为空时不得自动带出：报名口径下该学员本来就过不了报名校验；补课 / 试听口径下必须由操作人手工选择，前端不预填。

## 3. 状态机

### 3.1 班级 `edu_class.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 招生中 | 1 / 3 | 开班 / 取消 |
| 1 | 开课中 | 2 | 结课 |
| 2 | 已结课 | — | 终态 |
| 3 | 已取消 | — | 终态 |

### 3.2 班级学员 `edu_class_student.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 1 | 在读 | 2 / 3 | 转出 / 退班 |
| 2 | 已转出 | — | 终态 |
| 3 | 已退班 | — | 终态 |

状态机本票不变；转班迁移（`1 → 2` 原班 + 目标班新增 `1`）由 `API-079` 在同一事务完成。

## 4. 与其他模块的约束

- **班级课程集合 = 可排课范围（D-37）**：`05-schedule` 的排课计划（`API-073` / `API-074`）与手工新增课次（`API-060` / `API-061` / `API-066`）在 `class_id` 非空时，`course_id` 必须属于该班 `edu_class_course` 集合，否则返回 `CLASS_COURSE_NOT_EXISTS` 1_003_005_006；私教课次 `class_id` 为空，不受本约束。
- 移除班级课程不删除历史课次与课消：`edu_class_course` 只决定「后续还能排哪些课」，历史课次按自身 `course_id` 保留。
- `09-account` 账户粒度 `(student_id, course_id, teacher_id)` 不变（D-16）；班级只决定可排课程与入班资格，扣课仍按 `consume_course_id` 落到具体课程账户。
- 删除某门课程（03 模块）前先解除班级引用：`COURSE_REFERENCED` 的判据包含 `edu_class_course` 行。

## 5. 班级职责边界（D-21 / D-26 / D-28）

- 班级只表达「谁在这个班、这个班能排哪些课」，不决定扣哪门课；扣课以课次学员的实际消费课程为准。
- 班级课次容量取 `edu_class.capacity`；私教不进班级，人数上限取 `edu_course.max_students`。
- 一个学员可同时在多个班，不做 `is_primary` 主班标识（D-28）。
- 班级完结只停止生成新课次，不影响学员课时账户。

## 6. 多租户与校区口径

- 一个校区 = 一个租户（D-02）：系统无 `campus` 表、无 `campus_id` 字段；第二个校区 = 平台新开租户。
- 三张表全部 `extends TenantBaseDO`，`TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；`edu_class_course` 的唯一键与索引都以 `tenant_id` 打头，跨租户不可见。
- 出入参不出现 `tenantId`；租户由请求头 `tenant-id` 决定。新增的 `API-079` 同样走拦截器，不做手动租户过滤。

## 7. 权限点

| 权限点 | 权限码 | 覆盖接口 | 本票变化 |
|---|---|---|---|
| PERM-007 | `edu:class:query` | API-051、API-052、API-053、API-054、API-058 | 不变 |
| PERM-042 | `edu:class:create` | API-048 | 不变（新增时一并写课程，仍只要这一个权限点） |
| PERM-044 | `edu:class:update` | API-049、API-055、API-056、API-057、**API-079** | 不变（转班复用，不新增权限点） |
| PERM-009 | `edu:attendance:query` | **API-146** | 复用（上课记录是点名结果的班级视角，权限与点名查询一致，不新增权限点） |
| PERM-043 | `edu:class:delete` | API-050 | 不变 |

本票不新增、不删除权限点，模块权限点数仍为 4；`API-059` 作废后不回收其 `edu:class:update` 归属（该权限点仍由其余写接口使用）。

## 8. 配置项与默认值、非功能数字

| 配置项 | 默认值 | 说明 |
|---|---|---|
| `class.default-capacity` | `20` | 新增班级容量初值；租户配置 `edu_tenant_config`，11-setting 维护，04 只读 |
| `yudao.edu.tenant-expire-grace-days` | `7` | 宽限期届满后全部写接口返回 `TENANT_EXPIRED_READONLY` 1_003_000_005 |
| `yudao.edu.export-max-rows` | `2000` | 班级 / 学员列表导出上限 |

| 非功能项 | 数字 |
|---|---|
| 班级分页 `API-052` | NFR-09：P95 ≤ 500ms，P99 ≤ 800ms（含每行课程集合，一次 `IN` 查询批量取 `edu_class_course`，不做 N+1） |
| 班级学员分页 `API-054` | P95 ≤ 500ms |
| 单租户班级数上限 | 2,000（推导值：单租户在读学员 5,000 ÷ 20 人/班；已登记 `cross/05-nfr.md` §2） |
| 单班级课程数 | 1–50（`courseIds` 上限）；不设默认值，新建时至少选 1 门，前端不预选 |
| 单班级容量 | 1–500，默认 20（默认值取配置 `class.default-capacity`，见上表；来源 `11-setting/prd.md:142`） |
| 入班校验查询 | NFR-10：单次入班最多 2 次报名判定查询（课时账户 + 订单明细），P95 ≤ 200ms（`cross/05-nfr.md` §1） |
| 并发 | 50 VU × 10min 错误率 < 0.1%；同一 `(class_id, student_id)` 并发入班由唯一键 `uk_tenant_class_student` 兜底 |

## 9. 禁止改动区

- `yudao-framework/**`、`yudao-dependencies/pom.xml`、根 `pom.xml` 的 `<dependencyManagement>`、`yudao-module-system/**`、`yudao-module-infra/**`、`TenantServiceImpl`、`TenantPackageServiceImpl`。
- `sql/mysql/ruoyi-vue-pro.sql`、`sql/mysql/quartz.sql`；`/admin-api/system/**`、`/admin-api/infra/**`；登录与 `/system/auth/get-permission-info` 返回结构。
- 既有接口的路径、权限点与错误码：`API-050`～`API-058` 本票只改 `API-048` / `API-049` 的入参与错误码、`API-055` / `API-057` 的校验分支，其余字段不动；`API-059` 作废不转作他用。
- 表结构只允许本票声明的三处改动：删 `edu_class.course_id` 与 `idx_tenant_course`、删 `edu_class_course.is_primary`；不再动其他列。
- 允许新增的接线只有三处：根 `pom.xml` `<modules>`、`yudao-server/pom.xml` 依赖、`application.yaml` 的 `yudao.edu.*`。
