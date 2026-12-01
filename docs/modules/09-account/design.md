# 09 课时账户 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-19 `edu_student_course`

- 说明：学员课时账户
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`StudentCourseDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `teacher_id` | `bigint` | NO | `0` | 授课老师；0 = 班课共用账户，私教课按老师各自建账（v4.1 修正 3） |
| `sale_mode` | `tinyint` | NO | `1` | 售卖形态：1课时包 2周期班 3一对一 |
| `total_lessons` | `decimal(8,1)` | NO | `0.0` | 累计入账课时（含赠送） |
| `consumed_lessons` | `decimal(8,1)` | NO | `0.0` | 已消耗课时 |
| `refunded_lessons` | `decimal(8,1)` | NO | `0.0` | 退费作废课时 |
| `expired_lessons` | `decimal(8,1)` | NO | `0.0` | 过期作废课时 |
| `remaining_lessons` | `decimal(8,1)` | NO | `0.0` | 剩余课时（= 各有效批次剩余之和） |
| `negative_since` | `date` | YES | `NULL` | 首次转负日期，余额回正时清空（`FR-09-08`） |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 最近一次实付单价 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已耗尽 3已过期 4已退 5冻结 |
| `version` | `int` | NO | `0` | 乐观锁版本 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_student_course_teacher` | `tenant_id`, `student_id`, `course_id`, `teacher_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |
| 普通 | `idx_tenant_valid` | `tenant_id`, `status`, `remaining_lessons` |

### TBL-20 `edu_account_batch`

- 说明：课时入账批次
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`AccountBatchDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `account_id` | `bigint` | NO | `NULL` | 课时账户编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号（冗余） |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `order_id` | `bigint` | YES | `NULL` | 来源订单 |
| `order_item_id` | `bigint` | YES | `NULL` | 来源订单明细 |
| `batch_no` | `varchar(32)` | NO | `NULL` | 批次号，租户内唯一 |
| `source` | `tinyint` | NO | `1` | 来源：1报名 2赠送 3补差 4手工 |
| `purchased_lessons` | `decimal(8,1)` | NO | `0.0` | 购买课时 |
| `gift_lessons` | `decimal(8,1)` | NO | `0.0` | 赠送课时 |
| `consumed_lessons` | `decimal(8,1)` | NO | `0.0` | 已消耗课时 |
| `refunded_lessons` | `decimal(8,1)` | NO | `0.0` | 退费作废课时 |
| `expired_lessons` | `decimal(8,1)` | NO | `0.0` | 过期作废课时 |
| `remaining_lessons` | `decimal(8,1)` | NO | `0.0` | 剩余课时 |
| `valid_from` | `date` | YES | `NULL` | 有效期起 |
| `valid_to` | `date` | YES | `NULL` | 有效期止，空=永久 |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 实付单价 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已耗尽 3已过期 4已退 |
| `version` | `int` | NO | `0` | 乐观锁版本 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_batch_no` | `tenant_id`, `batch_no` |
| 普通 | `idx_tenant_account` | `tenant_id`, `account_id`, `status`, `valid_to` |
| 普通 | `idx_tenant_order` | `tenant_id`, `order_id` |

### TBL-21 `edu_lesson_consume`

- 说明：课消流水
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`LessonConsumeDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_course_id` | `bigint` | NO | `NULL` | 课时账户编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号（冗余） |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `class_id` | `bigint` | YES | `NULL` | 班级编号 |
| `lesson_id` | `bigint` | YES | `NULL` | 课次编号 |
| `lesson_student_id` | `bigint` | YES | `NULL` | 课次学员编号（点名行） |
| `type` | `tinyint` | NO | `NULL` | 类型：0购买 1上课扣减 2撤销 3调整 4赠送 5退费 6过期 |
| `lessons` | `decimal(8,1)` | NO | `NULL` | 变动课时，有符号：增为正、扣为负 |
| `before_lessons` | `decimal(8,1)` | NO | `NULL` | 变动前余额 |
| `after_lessons` | `decimal(8,1)` | NO | `NULL` | 变动后余额 |
| `occurred_time` | `datetime` | NO | `NULL` | 发生时间 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `revoke_of_id` | `bigint` | YES | `NULL` | 被撤销的原流水编号 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已撤销 |
| `active_lesson_student_id` | `bigint` | YES | `NULL` | 有效行课次学员：status=1 时等于 lesson_student_id，用于部分唯一 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_active_lesson_student_type` | `tenant_id`, `active_lesson_student_id`, `type` |
| 普通 | `idx_tenant_account_time` | `tenant_id`, `student_course_id`, `occurred_time` |
| 普通 | `idx_tenant_student_time` | `tenant_id`, `student_id`, `occurred_time` |
| 普通 | `idx_tenant_type_time` | `tenant_id`, `type`, `occurred_time` |
| 普通 | `idx_tenant_batch_time` | `tenant_id`, `batch_id`, `occurred_time` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-110 | GET | `/admin-api/edu/student-course/list-by-student?studentId=` | `edu:account:query` | studentId: Long | List<EduStudentCourseRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 课时账户按学员列表 |
| API-111 | GET | `/admin-api/edu/student-course/get?id=` | `edu:account:query` | id: Long | EduStudentCourseRespVO | `ACCOUNT_NOT_EXISTS` 1_003_010_000 | 课时账户查询详情 |
| API-112 | GET | `/admin-api/edu/student-course/page` | `edu:account:query` | EduStudentCoursePageReqVO | PageResult<EduStudentCourseRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 课时账户分页查询 |
| API-113 | GET | `/admin-api/edu/student-course/consume-page` | `edu:account:query` | EduLessonConsumePageReqVO | PageResult<EduLessonConsumeRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 流水分页 |
| API-114 | POST | `/admin-api/edu/student-course/adjust` | `edu:account:adjust` | EduAccountAdjustReqVO | Long（流水 id） | `ACCOUNT_NOT_EXISTS` 1_003_010_000；`EDU_PARAM_ERROR` 1_003_000_000 | 手工调整（只写流水） |
| API-115 | PUT | `/admin-api/edu/student-course/freeze?id=` | `edu:account:freeze` | id: Long | Boolean | `ACCOUNT_NOT_EXISTS` 1_003_010_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课时账户freeze |
| API-116 | PUT | `/admin-api/edu/student-course/unfreeze?id=` | `edu:account:unfreeze` | id: Long | Boolean | `ACCOUNT_NOT_EXISTS` 1_003_010_000；`EDU_PARAM_ERROR` 1_003_000_000 | 课时账户unfreeze |
| API-117 | GET | `/admin-api/edu/account/negative-page` | `edu:account:query` | EduAccountNegativePageReqVO | PageResult<EduAccountNegativeRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 欠课时学员清单（`FR-09-08`） |
| API-118 | GET | `/admin-api/edu/account/negative-export` | `edu:account:export` | EduAccountNegativePageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | 欠课时学员清单导出（`FR-09-08`） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 账户 `edu_student_course.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 1 | 有效 | 2 / 3 / 4 / 5 | 耗尽 / 过期 / 退费 / 冻结 |
| 2 | 已耗尽 | 1 | 追加批次 |
| 3 | 已过期 | 1 | 追加批次 |
| 4 | 已退 | 1 | 重新报名 |
| 5 | 冻结 | 1 | 解冻 |

### 3.2 批次 `edu_account_batch.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 1 | 有效 | 2 / 3 / 4 | 耗尽 / 过期 / 退费 |
| 2 | 已耗尽 | — | 终态 |
| 3 | 已过期 | — | 终态 |
| 4 | 已退 | — | 终态 |

## 4. 与其他模块的约束

- M5 是破坏性重构：旧表一订单一账户，新表 `(student_id, course_id, teacher_id)` 唯一 + 批次表（班课 `teacher_id=0`）；迁移方案见 `MIGRATION-NOTES.md`。
- 流水表 `edu_lesson_consume` 新增 `batch_id`，历史流水需按订单回填。

## 5. 账户模型与扣课顺序（M5 / M6 / D-04 / D-16）

### 5.1 余额恒等式

- 账户：`remaining_lessons = Σ 有效批次(batch.remaining_lessons)`。
- 流水：`after_lessons = before_lessons + lessons`，`lessons` 有符号（入账正、扣课负、退费负、过期负、调整正负均可）。
- 账户级：`total_lessons − consumed_lessons − refunded_lessons − expired_lessons = remaining_lessons`，每日对账任务校验。

### 5.2 扣课判定链（唯一口径）

1. 在账户 `(student_id, course_id, teacher_id)` 内取 `status = 1 有效` 且 `remaining_lessons > 0` 且未过期的批次；班课账户 `teacher_id = 0`，私教账户按老师各自独立。
2. `account.gift.deduct-last = true`（默认）时，赠送批次（`source = 2 赠送`）整体排到最后；为 `false` 时与购买批次一起排序。
3. 其余批次按 `account.deduct.order` 排序：`expire_first`（默认）= `valid_to` 升序、NULL 最后；`enroll_first` = 入账时间升序。
4. 同排序键按批次 id 升序，逐批扣减直到扣完本次课时。
5. 余额不足：`attendance.allow-negative = true` 时允许扣成负数并写 `negative_since`；为 `false` 时返回 `ACCOUNT_INSUFFICIENT` 1_003_010_001。

### 5.3 幂等与并发

- 唯一键 `uk_tenant_active_lesson_student_type(tenant_id, active_lesson_student_id, type)`：`active_lesson_student_id` 是生成列，`status = 1` 时等于 `lesson_student_id`，撤销后变 NULL，可合法追加补扣流水。
- 账户扣减用 `version` 乐观锁，重试 3 次（`yudao.edu.account-retry-times`），仍冲突返回 `EDU_CONCURRENT_CONFLICT`。
- 同一点名重复提交返回 `CONSUME_DUPLICATE` 1_003_010_003。

### 5.4 退费与过期

- 退费：按批次倒序作废（先扣最后入账的批次），写 `type = 5 退费` 负流水，`refunded_lessons` 累加。
- 过期：每日 01:00 `eduAccountExpireJob` 把 `valid_to < 今天` 的批次置为已过期，写 `type = 6 过期` 负流水，`account.expire.auto` 控制是否自动执行；全系统只有这一个过期任务。

### 5.5 班课与私教账户

- 班课：`teacher_id = 0`，一个学员一门课一条账户，教师变动不影响余额。
- 私教：`teacher_id` = 授课老师，同一门课不同老师各自一条账户、各自扣课（v4.1 修正 3）。
- 开单时账户键由「学员 + 课程 + 老师」确定；形态互斥只在这个键内判断（v4.1 修正 5）。
