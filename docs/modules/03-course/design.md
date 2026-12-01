# 03 课程与收费 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-05 `edu_course`

- 说明：课程
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`CourseDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(100)` | NO | `NULL` | 课程名称 |
| `code` | `varchar(50)` | YES | `NULL` | 课程编码，租户内唯一 |
| `class_type` | `tinyint` | NO | `2` | 班型：1一对一 2班课 |
| `deduct_mode` | `tinyint` | NO | `1` | 扣课方式：1按课时 2按天 |
| `total_lessons` | `decimal(6,1)` | NO | `0.0` | 标准总课时（历史字段，扣课以课次 dec_count 为准） |
| `lesson_minutes` | `int` | NO | `45` | 单次课时长（分钟） |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 课时单价 |
| `valid_days` | `int` | NO | `0` | 有效期天数，0=永久 |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `sort` | `int` | NO | `0` | 排序 |
| `description` | `varchar(500)` | YES | `NULL` | 课程说明 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |
| `max_students` | `int` | NO | `0` | 人数上限：私教 1/2/3；0 = 按班级容量 |
| `dec_lessons` | `decimal(4,1)` | NO | `1.0` | 默认每次扣课时数 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_code` | `tenant_id`, `code` |
| 普通 | `idx_tenant_status` | `tenant_id`, `status` |

### TBL-06 `edu_course_price`

- 说明：课程标准收费
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`CoursePriceDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `name` | `varchar(100)` | NO | `NULL` | 价目名称，同课程内唯一 |
| `price_type` | `tinyint` | NO | `1` | 价格类型：1课时包 2周期班 3一对一 |
| `total_lessons` | `decimal(6,1)` | NO | `0.0` | 总课时（课时包/一对一） |
| `gift_lessons` | `decimal(6,1)` | NO | `0.0` | 赠送课时 |
| `price` | `decimal(12,2)` | NO | `0.00` | 标准售价 |
| `valid_days` | `int` | NO | `0` | 有效期天数，0=永久 |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `sort` | `int` | NO | `0` | 排序 |
| `description` | `varchar(500)` | YES | `NULL` | 说明 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_course_name` | `tenant_id`, `course_id`, `name` |
| 普通 | `idx_tenant_course` | `tenant_id`, `course_id`, `status` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-037 | POST | `/admin-api/edu/course/create` | `edu:course:create` | EduCourseSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；COURSE_CODE_DUPLICATE | 课程新增 |
| API-038 | PUT | `/admin-api/edu/course/update` | `edu:course:update` | EduCourseSaveReqVO | Boolean | `COURSE_NOT_EXISTS` 1_003_004_000 | 课程修改 |
| API-039 | DELETE | `/admin-api/edu/course/delete?id=` | `edu:course:delete` | id: Long | Boolean | `COURSE_NOT_EXISTS` 1_003_004_000 | 课程删除 |
| API-040 | GET | `/admin-api/edu/course/get?id=` | `edu:course:query` | id: Long | EduCourseRespVO | `COURSE_NOT_EXISTS` 1_003_004_000 | 课程查询详情 |
| API-041 | GET | `/admin-api/edu/course/page` | `edu:course:query` | EduCoursePageReqVO | PageResult<EduCourseRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 课程分页查询 |
| API-042 | GET | `/admin-api/edu/course/simple-list` | `edu:course:query` | EduCourseSimpleReqVO（可空） | List<EduCourseSimpleRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 课程下拉列表 |
| API-043 | PUT | `/admin-api/edu/course/update-status` | `edu:course:update` | EduCourseUpdateStatusReqVO | Boolean | `COURSE_NOT_EXISTS` 1_003_004_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课程update-status |
| API-044 | POST | `/admin-api/edu/course-price/create` | `edu:course:price:create` | EduCoursePriceSaveReqVO | Long（新建主键） | `COURSE_NOT_EXISTS` 1_003_004_000；`EDU_PARAM_ERROR` 1_003_000_000 | 新增课程标准收费 |
| API-045 | PUT | `/admin-api/edu/course-price/update` | `edu:course:price:update` | EduCoursePriceSaveReqVO | Boolean | `COURSE_PRICE_NOT_EXISTS` 1_003_004_004 | 修改课程标准收费 |
| API-046 | DELETE | `/admin-api/edu/course-price/delete?id=` | `edu:course:price:delete` | id: Long | Boolean | `COURSE_PRICE_REFERENCED` 1_003_004_005 | 删除课程标准收费（被引用时拒绝） |
| API-047 | GET | `/admin-api/edu/course-price/list?courseId=` | `edu:course:query` | courseId: Long | List<EduCoursePriceRespVO> | `COURSE_NOT_EXISTS` 1_003_004_000 | 课程可用价目列表（开单选价用） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 课程 `edu_course.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 启用 | 1 | 停用 |
| 1 | 停用 | 0 | 启用 |

### 3.2 收费标准 `edu_course_price.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 启用 | 1 | 停用 |
| 1 | 停用 | 0 | 启用 |

停用只影响新开单，不回溯已开订单。

## 4. 与其他模块的约束

- `class_type` 语义由「1一对一 2班课」改为「1 一对一 / 2 一对多（班课）」，取值不变、含义以 M4 为准。
- 收费标准是新增表（M2），旧设计只有课程上的单一单价。
