# 04 班级与分班 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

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
| `course_id` | `bigint` | NO | `NULL` | 主课程编号；仅列表默认展示与排课默认值，多课程见 edu_class_course（D-30） |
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
| 普通 | `idx_tenant_course` | `tenant_id`, `course_id` |
| 普通 | `idx_tenant_status` | `tenant_id`, `status` |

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
| `status` | `tinyint` | NO | `1` | 状态：1在读 2已转班 3已退班 |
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

### TBL-26 `edu_class_course`

- 说明：班级关联课程
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`ClassCourseDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 该班该课程的每次扣课数；0 = 取课程 dec_lessons |
| `is_primary` | `bit(1)` | NO | `b'0'` | 是否主课程：仅用于列表默认展示，不影响扣课 |
| `sort` | `int` | NO | `0` | 排序 |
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

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-048 | POST | `/admin-api/edu/class/create` | `edu:class:create` | EduClassSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | 班级新增 |
| API-049 | PUT | `/admin-api/edu/class/update` | `edu:class:update` | EduClassSaveReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000 | 班级修改 |
| API-050 | DELETE | `/admin-api/edu/class/delete?id=` | `edu:class:delete` | id: Long | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000 | 班级删除 |
| API-051 | GET | `/admin-api/edu/class/get?id=` | `edu:class:query` | id: Long | EduClassRespVO | `CLASS_NOT_EXISTS` 1_003_005_000 | 班级查询详情 |
| API-052 | GET | `/admin-api/edu/class/page` | `edu:class:query` | EduClassPageReqVO | PageResult<EduClassRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 班级分页查询 |
| API-053 | GET | `/admin-api/edu/class/simple-list` | `edu:class:query` | EduClassSimpleReqVO（可空） | List<EduClassSimpleRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 班级下拉列表 |
| API-054 | GET | `/admin-api/edu/class/student-page?classId=` | `edu:class:query` | EduClassStudentPageReqVO | PageResult<EduClassStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 班级student-page |
| API-055 | POST | `/admin-api/edu/class/add-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_FULL` 1_003_005_002；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`EDU_PARAM_ERROR` 1_003_000_000 | 班级add-student |
| API-056 | PUT | `/admin-api/edu/class/remove-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`EDU_PARAM_ERROR` 1_003_000_000 | 班级remove-student |
| API-057 | POST | `/admin-api/edu/class/add-students` | `edu:class:update` | EduClassStudentBatchReqVO | EduClassStudentBatchRespVO | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_FULL` 1_003_005_002；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`EDU_PARAM_ERROR` 1_003_000_000 | 班级add-students |
| API-058 | GET | `/admin-api/edu/class/course-list?classId=` | `edu:class:query` | classId: Long | List<EduClassCourseRespVO> | `CLASS_NOT_EXISTS` 1_003_005_000 | 班级关联课程列表（D-30） |
| API-059 | PUT | `/admin-api/edu/class/update-courses` | `edu:class:update` | EduClassCourseSaveReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`COURSE_NOT_EXISTS` 1_003_004_000；`CLASS_COURSE_NOT_EXISTS` 1_003_005_006 | 设置班级关联课程（全量覆盖） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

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

## 4. 与其他模块的约束

- v4.1 修正 4：撤销「订单-分班强制关联」，补 `consume_course_id` 与 `reason` 两列；不做主班标识（D-28；`OP-06` 已关闭）。

## 5. 班级职责边界（D-21 / D-26 / D-28）

- 班级只表达「谁在这个班」，不决定扣哪门课；扣课以课次学员的实际消费课程为准。
- 班级课次容量取 `edu_class.capacity`；私教不进班级，人数上限取 `edu_course.max_students`。
- 一个学员可同时在多个班，不做 `is_primary` 主班标识（D-28）。
- 班级完结只停止生成新课次，不影响学员课时账户。
