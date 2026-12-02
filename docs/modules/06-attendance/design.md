# 06 点名与考勤 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-12 `edu_lesson_student`

- 说明：课次学员
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`LessonStudentDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `lesson_id` | `bigint` | NO | `NULL` | 课次编号 |
| `class_id` | `bigint` | YES | `NULL` | 班级编号；为空 = 补课/调课生 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `consume_course_id` | `bigint` | NO | `0` | 实际消费课程：扣课账户由此决定 |
| `consume_teacher_id` | `bigint` | NO | `0` | 实际消费老师：私教账户维度，班课为 0 |
| `status` | `tinyint` | NO | `0` | 状态：0未点名 1出勤 2缺勤 3请假 4补课 |
| `join_reason` | `tinyint` | NO | `1` | 加入原因：1班级名单 2约课 3补课 4调课（D-35） |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 实扣课时数 |
| `deducted` | `bit(1)` | NO | `b'0'` | 是否已扣课 |
| `check_time` | `datetime` | YES | `NULL` | 点名时间 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `score` | `tinyint` | YES | `NULL` | 课堂评分 1-5 |
| `evaluation` | `varchar(200)` | YES | `NULL` | 课堂评价 |
| `remark` | `varchar(200)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_lesson_student` | `tenant_id`, `lesson_id`, `student_id` |
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |
| 普通 | `idx_tenant_class` | `tenant_id`, `class_id` |

### TBL-13 `edu_lesson_teacher`

- 说明：课次老师
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`LessonTeacherDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `lesson_id` | `bigint` | NO | `NULL` | 课次编号 |
| `teacher_id` | `bigint` | NO | `NULL` | 老师编号 |
| `type` | `tinyint` | NO | `1` | 类型：1主讲 2助教 |
| `commission` | `decimal(10,2)` | NO | `0.00` | 本次课时费 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_lesson_teacher` | `tenant_id`, `lesson_id`, `teacher_id` |
| 普通 | `idx_tenant_teacher` | `tenant_id`, `teacher_id` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-079 | GET | `/admin-api/edu/lesson-student/list-by-lesson?lessonId=` | `edu:attendance:query` | lessonId: Long | List<EduLessonStudentRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | lesson-student按课次列表 |
| API-080 | POST | `/admin-api/edu/lesson-student/check` | `edu:attendance:check` | EduLessonStudentCheckReqVO | EduLessonStudentCheckRespVO | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 单个点名 |
| API-081 | POST | `/admin-api/edu/lesson-student/batch-check` | `edu:attendance:check` | EduLessonStudentBatchCheckReqVO | EduLessonStudentBatchCheckRespVO | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 批量点名 |
| API-082 | PUT | `/admin-api/edu/lesson-student/update-status` | `edu:attendance:update` | EduLessonStudentUpdateStatusReqVO | Boolean | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 改状态（含冲正） |
| API-083 | PUT | `/admin-api/edu/lesson-student/revoke` | `edu:attendance:revoke` | EduLessonStudentRevokeReqVO | Boolean | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 撤销 |
| API-084 | GET | `/admin-api/edu/lesson-student/page` | `edu:attendance:query` | EduLessonStudentPageReqVO | PageResult<EduLessonStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 课次学员记录 |
| API-085 | GET | `/admin-api/edu/lesson-student/student-page?studentId=` | `edu:attendance:query` | EduLessonStudentPageReqVO | PageResult<EduLessonStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 学员上课记录 |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

### 2.1 班级维度上课记录接口（ALTA-21）

班级详情「上课记录」页签新增 `API-146 GET /admin-api/edu/class/lesson-record-page?classId=`（登记在 `04-class/design.md`，权限复用 `edu:attendance:query`）。它与本模块 `API-085` 的差异：

| 维度 | API-146（班级维度） | API-085（学员维度） |
|---|---|---|
| 查询主体 | 一个班的全部已点名课次 | 一个学员的全部上课记录 |
| 粒度 | 课次级汇总（应到/实到/缺勤/请假/扣课合计） | 学员 × 课次逐行明细 |
| 主表 | `edu_lesson`（`status = 1`）+ `edu_lesson_student` 聚合 | `edu_lesson_student` |
| 状态过滤 | 只返回已点名课次（`D-43`） | 全部点名状态 |
| 权限点 | `edu:attendance:query`（复用） | `edu:attendance:query` |
| 下钻 | 行内「查看名单」调 `API-079 list-by-lesson` | 无 |

本模块表结构（TBL-12 / TBL-13）与既有接口零改动；`API-146` 是只读聚合，聚合口径与点名扣课链路一致（`deductLessons` = `SUM(dec_lessons) WHERE deducted = 1`）。

## 3. 状态机

### 3.1 课次学员 `edu_lesson_student.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 未点名 | 1 / 2 / 3 / 4 | 点名 |
| 1 | 出勤 | 0（撤销） | 撤销 |
| 2 | 缺勤 | 0（撤销） | 撤销 |
| 3 | 请假 | 0（撤销） | 撤销 |
| 4 | 补课 | 0（撤销） | 撤销 |

撤销窗口由平台配置 `yudao.edu.attendance-revoke-days`（默认 60）控制。

## 4. 与其他模块的约束

- 扣课规则 D-05：出勤扣、缺勤扣、请假不扣、补课不扣；对应租户开关 `attendance.absent.deduct=true`、`attendance.leave.deduct=false`、`attendance.makeup.deduct=false`。

## 5. 点名与扣课链路（R1–R3）

1. 名单来源：班级课次按 `edu_class_student` 在读学员补齐 `edu_lesson_student`；补课/调课生手工插入一行，`class_id` 为空。
2. 扣课账户由 `consume_course_id` + `consume_teacher_id` 决定，不由班级决定（D-26）；未填时从班级学员默认值带出，班课 `consume_teacher_id=0`。
3. 扣课时数取课次 `dec_count`（R4），写入 `edu_lesson_student.dec_lessons`；出勤/缺勤按 D-05 扣，请假/补课不扣。
4. 点名 = 改 `status` + `deducted` 并写一条 `type=1` 流水；撤销 = `type=2` 反向流水，不改历史行，60 天窗口由 `yudao.edu.attendance-revoke-days` 控制。
5. 重复扣课由 `uk_tenant_active_lesson_student_type(tenant_id, active_lesson_student_id, type)` 兜底（D-08）。
