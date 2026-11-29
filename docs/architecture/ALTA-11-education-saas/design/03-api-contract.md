# 03 · 接口契约

## 0. 通用约定

- 前缀：`/admin-api/edu/**`（前端经 vben 代理 `/admin-api` → 48080）
- 统一响应：`CommonResult<T>` — `{ code, data, msg }`；成功 `code=0`
- 分页：请求 `pageNo`（≥1，默认 1）、`pageSize`（1..200，默认 10）；响应 `PageResult<T>` — `{ list, total }`
- 时间：`yyyy-MM-dd HH:mm:ss`（`LocalDateTime`）/ `yyyy-MM-dd`（`LocalDate`）/ `HH:mm:ss`（`LocalTime`）
- 金额 `BigDecimal` 两位；课时 `BigDecimal` 一位
- 租户：由网关注入的 `tenant-id` 请求头 + `TenantContextHolder` 决定，**接口不接受租户入参**
- 鉴权：所有接口必须带 `Authorization: Bearer <token>`，且必须标 `@PreAuthorize`
- 幂等：订单/收款/退费/点名创建类接口接受 `clientToken`（≤64 字符），同人同 token 24h 内返回首次结果
- 逻辑删除：删除接口只置 `deleted=1`；已引用的主数据（课程、班级）删除前校验引用

错误码段 `1_003_xxx_xxx`：

| 段 | 领域 |
|---|---|
| `1_003_000_xxx` | 通用（参数、租户、并发） |
| `1_003_001_xxx` | 学员 |
| `1_003_002_xxx` | 跟进 |
| `1_003_003_xxx` | 试听 |
| `1_003_004_xxx` | 课程 |
| `1_003_005_xxx` | 班级 |
| `1_003_006_xxx` | 课次 |
| `1_003_007_xxx` | 点名 |
| `1_003_008_xxx` | 订单 |
| `1_003_009_xxx` | 收款/退费 |
| `1_003_010_xxx` | 课时账户/课消 |
| `1_003_011_xxx` | 对账 |
| `1_003_012_xxx` | 配置/导入导出 |

## 0.1 编号规则与 VO 命名（`API-` 规范）

- 接口编号 `API-001` – `API-124`，按本文档出现顺序连续编号，不跳号；子票、验收用例、审查意见一律引用本编号。
- 请求体统一命名 `Edu<实体>SaveReqVO`（新增/修改）、`Edu<实体>PageReqVO`（分页查询）、`Edu<实体><动作>ReqVO`（动作类）；响应体 `Edu<实体>RespVO`、`Edu<实体>SimpleRespVO`（下拉）、`PageResult<Edu<实体>RespVO>`。
- 路径参数与查询参数在「入参」列直接写类型（`id: Long`、`period: String`）；写 `—` 表示无入参。
- 「错误码」列只列该接口**主动抛出**的业务错误码，`@Valid` 校验失败统一 `EDU_PARAM_ERROR`（1_003_000_000）；未列出的系统级错误（401/403/500）不重复登记。
- 所有接口前缀 `/admin-api`，租户由请求头 `tenant-id` 决定，接口内不出现 `tenantId` 参数。

## 1. 错误码清单

| 常量 | 码 | 消息 |
|---|---|---|
| `EDU_PARAM_ERROR` | 1_003_000_000 | 参数不正确：{} |
| `EDU_CONCURRENT_CONFLICT` | 1_003_000_001 | 操作过于频繁，请稍后重试 |
| `EDU_IDEMPOTENT_REPEAT` | 1_003_000_002 | 请勿重复提交 |
| `STUDENT_NOT_EXISTS` | 1_003_001_000 | 学员不存在 |
| `STUDENT_NO_DUPLICATE` | 1_003_001_001 | 学员编号已存在 |
| `STUDENT_MOBILE_DUPLICATE` | 1_003_001_002 | 该手机号已有学员，请确认是否重复 |
| `STUDENT_STATUS_INVALID` | 1_003_001_003 | 学员当前状态不允许该操作 |
| `STUDENT_HAS_ACCOUNT` | 1_003_001_004 | 学员存在有效课时账户，不能删除 |
| `GUARDIAN_NOT_EXISTS` | 1_003_001_010 | 监护人不存在 |
| `GUARDIAN_PRIMARY_REQUIRED` | 1_003_001_011 | 至少保留一个主联系人 |
| `FOLLOW_UP_NOT_EXISTS` | 1_003_002_000 | 跟进记录不存在 |
| `FOLLOW_UP_FINISHED` | 1_003_002_001 | 跟进已完成，不能修改 |
| `TRIAL_NOT_EXISTS` | 1_003_003_000 | 试听记录不存在 |
| `TRIAL_STATUS_INVALID` | 1_003_003_001 | 试听状态不允许该操作 |
| `COURSE_NOT_EXISTS` | 1_003_004_000 | 课程不存在 |
| `COURSE_CODE_DUPLICATE` | 1_003_004_001 | 课程编码已存在 |
| `COURSE_DISABLED` | 1_003_004_002 | 课程已停用 |
| `COURSE_REFERENCED` | 1_003_004_003 | 课程已被班级或订单引用，不能删除 |
| `CLASS_NOT_EXISTS` | 1_003_005_000 | 班级不存在 |
| `CLASS_STUDENT_DUPLICATE` | 1_003_005_001 | 学员已在该班级 |
| `CLASS_FULL` | 1_003_005_002 | 班级人数已满 |
| `CLASS_STUDENT_NOT_EXISTS` | 1_003_005_003 | 班级学员不存在 |
| `LESSON_NOT_EXISTS` | 1_003_006_000 | 课次不存在 |
| `LESSON_TEACHER_CONFLICT` | 1_003_006_001 | 老师在该时段已有课程 |
| `LESSON_CLASSROOM_CONFLICT` | 1_003_006_002 | 教室在该时段已被占用 |
| `LESSON_HAS_ATTENDANCE` | 1_003_006_003 | 课次已点名，不能调整 |
| `LESSON_STATUS_INVALID` | 1_003_006_004 | 课次状态不允许该操作 |
| `ATTENDANCE_NOT_EXISTS` | 1_003_007_000 | 点名记录不存在 |
| `ATTENDANCE_REVOKE_EXPIRED` | 1_003_007_001 | 超过 60 天，不能撤销点名 |
| `ATTENDANCE_STATUS_INVALID` | 1_003_007_002 | 点名状态不允许该操作 |
| `ORDER_NOT_EXISTS` | 1_003_008_000 | 订单不存在 |
| `ORDER_STATUS_INVALID` | 1_003_008_001 | 订单状态不允许该操作 |
| `ORDER_AMOUNT_MISMATCH` | 1_003_008_002 | 订单金额与明细不一致 |
| `PAYMENT_NOT_EXISTS` | 1_003_009_000 | 收款记录不存在 |
| `PAYMENT_AMOUNT_EXCEED` | 1_003_009_001 | 收款金额超过应收 |
| `REFUND_AMOUNT_EXCEED` | 1_003_009_002 | 退费金额超过实付 |
| `REFUND_LESSON_EXCEED` | 1_003_009_003 | 退费课时超过可退课时 |
| `ACCOUNT_NOT_EXISTS` | 1_003_010_000 | 课时账户不存在 |
| `ACCOUNT_INSUFFICIENT` | 1_003_010_001 | 课时余额不足 |
| `ACCOUNT_FROZEN` | 1_003_010_002 | 课时账户已冻结 |
| `CONSUME_DUPLICATE` | 1_003_010_003 | 该点名已扣课，请勿重复操作 |
| `RECONCILE_NOT_EXISTS` | 1_003_011_000 | 对账批次不存在 |
| `RECONCILE_LOCKED` | 1_003_011_001 | 对账批次已锁定 |
| `RECONCILE_HAS_DIFF` | 1_003_011_002 | 存在差异，不能确认 |
| `CONFIG_KEY_NOT_EXISTS` | 1_003_012_000 | 配置项不存在 |
| `IMPORT_ROW_ERROR` | 1_003_012_001 | 第 {} 行：{} |
| `EXPORT_ROWS_EXCEED` | 1_003_012_002 | 导出数据超过 2000 行，请缩小范围 |
| `DICT_ITEM_REFERENCED` | 1_003_012_003 | 字典项已被业务数据引用，不能删除，请改为停用 |
| `DICT_TYPE_NOT_EXISTS` | 1_003_012_004 | 字典类型不存在 |
| `DICT_TYPE_DUPLICATE` | 1_003_012_005 | 字典类型已存在 |
| `DICT_VALUE_DUPLICATE` | 1_003_012_006 | 同一字典类型下该值已存在 |
| `TENANT_EXPIRED_READONLY` | 1_003_000_005 | 套餐已到期，当前为只读状态 |
| `TEACHER_NOT_EXISTS` | 1_003_013_000 | 老师不存在 |
| `TEACHER_REFERENCED` | 1_003_013_001 | 老师已有排课，不能删除 |
| `REFUND_NOT_EXISTS` | 1_003_009_004 | 退费单不存在 |

## 2. 接口总表

### 2.1 学员 `/edu/student`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-001 | POST | `/create` | `edu:student:create` | EduStudentSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；STUDENT_NO_DUPLICATE / STUDENT_MOBILE_DUPLICATE | 新建学员 |
| API-002 | PUT | `/update` | `edu:student:update` | EduStudentSaveReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000 | 修改 |
| API-003 | DELETE | `/delete?id=` | `edu:student:delete` | id: Long | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000 | 删除（校验账户） |
| API-004 | DELETE | `/delete-list?ids=` | `edu:student:delete` | ids: Long[] | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000 | 批量删除 |
| API-005 | GET | `/get?id=` | `edu:student:query` | id: Long | EduStudentRespVO | `STUDENT_NOT_EXISTS` 1_003_001_000 | 详情 |
| API-006 | GET | `/page` | `edu:student:query` | EduStudentPageReqVO | PageResult<EduStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 分页 |
| API-007 | GET | `/simple-list` | `edu:student:query` | EduStudentSimpleReqVO（可空） | List<EduStudentSimpleRespVO> | — | 下拉（id+name+studentNo） |
| API-008 | PUT | `/assign` | `edu:student:assign` | EduStudentAssignReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 分配跟进人 |
| API-009 | PUT | `/transfer-pool` | `edu:student:assign` | EduStudentTransferPoolReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 移入公有池 |
| API-010 | PUT | `/claim` | `edu:student:claim` | EduStudentClaimReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 领取 |
| API-011 | GET | `/pool-page` | `edu:student:pool:query` | EduStudentPageReqVO | PageResult<EduStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 公有池分页 |
| API-012 | PUT | `/update-status` | `edu:student:status` | EduStudentUpdateStatusReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 标记流失/结课（受状态机约束） |
| API-013 | GET | `/check-mobile?mobile=` | `edu:student:query` | mobile: String | Boolean | — | 查重 |
| API-014 | GET | `/export` | `edu:student:export` | EduStudentPageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | 导出 |
| API-015 | GET | `/get-import-template` | `edu:student:import` | — | void（Excel 流） | — | 模板 |
| API-016 | POST | `/import` | `edu:student:import` | MultipartFile file | EduStudentImportRespVO | `IMPORT_ROW_ERROR` 1_003_012_001 | 导入 |

`POST /create` 请求：

```json
{
  "name": "张三",
  "gender": 1,
  "birthday": "2015-03-02",
  "mobile": "13800138000",
  "school": "实验小学",
  "grade": "三年级",
  "address": "XX 路 1 号",
  "idCard": "110101201503021234",
  "source": "地推",
  "intentionLevel": "A",
  "trackUserId": 1024,
  "learningManagerId": 1025,
  "tags": "重点,双胞胎",
  "remark": "",
  "guardians": [
    { "name": "张父", "relation": "父", "mobile": "13900139000", "isPrimary": true }
  ]
}
```

查询参数（**审查整改第 7 条**，原文档只在文字里提到 `force`，未进契约）：

| 参数 | 类型 | 必填 | 默认 | 说明 |
|---|---|---|---|---|
| `force` | boolean | 否 | `false` | 手机号疑似重复时是否强制保存。`false` 且命中重复 → 返回 `1_003_001_002`；`true` → 跳过查重直接保存 |

响应：`CommonResult<Long>`（学员 ID）。
错误：`1_003_001_002` 重复手机号（**警告级**：前端弹「该手机号已有学员，是否继续」→ 确认后带 `force=true` 重新提交）、`1_003_001_001` 编号冲突。

前端协议（写死，避免两端各自实现）：首次提交 `force` 省略 → 收到 code `1_003_001_002` → 弹确认框 → 用户点「继续」→ 原 payload 加 `"force": true` 重提；点「取消」→ 不重提。

`GET /page` 查询参数：`name`、`mobile`、`status`（可多值）、`source`（可多值）、`intentionLevel`（可多值）、`trackUserId`、`createTime`（区间数组）、`nextTrackTime`（区间）、`pageNo`、`pageSize`。
响应 `PageResult<StudentRespVO>`：`id, studentNo, name, gender, mobile（脱敏）, avatar, source, intentionLevel, status, trackUserId, trackUserName, nextTrackTime, createTime`。

### 2.2 监护人 `/edu/student-guardian`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-017 | GET | `/list?studentId=` | `edu:student:query` | studentId: Long | List<EduStudentGuardianRespVO> | — | — |
| API-018 | POST | `/create` | `edu:student:update` | EduStudentGuardianSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-019 | PUT | `/update` | `edu:student:update` | EduStudentGuardianSaveReqVO | Boolean | `GUARDIAN_NOT_EXISTS` 1_003_001_010 | — |
| API-020 | DELETE | `/delete?id=` | `edu:student:update` | id: Long | Boolean | `GUARDIAN_NOT_EXISTS` 1_003_001_010 | — |
| API-021 | PUT | `/set-primary?id=` | `edu:student:update` | id: Long | Boolean | `GUARDIAN_NOT_EXISTS` 1_003_001_010；`EDU_PARAM_ERROR` 1_003_000_000 | — |

### 2.3 跟进 `/edu/follow-up`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-022 | POST | `/create` | `edu:follow-up:create` | EduFollowUpSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-023 | PUT | `/update` | `edu:follow-up:update` | EduFollowUpSaveReqVO | Boolean | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000 | — |
| API-024 | DELETE | `/delete?id=` | `edu:follow-up:delete` | id: Long | Boolean | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000 | — |
| API-025 | GET | `/get?id=` | `edu:follow-up:query` | id: Long | EduFollowUpRespVO | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000 | — |
| API-026 | GET | `/page` | `edu:follow-up:query` | EduFollowUpPageReqVO | PageResult<EduFollowUpRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-027 | GET | `/timeline?studentId=` | `edu:follow-up:query` | studentId: Long | List<EduFollowUpRespVO> | — | — |
| API-028 | PUT | `/finish?id=` | `edu:follow-up:update` | id: Long | Boolean | `FOLLOW_UP_NOT_EXISTS` 1_003_002_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-029 | GET | `/todo-page` | `edu:follow-up:query` | EduFollowUpPageReqVO | PageResult<EduFollowUpRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |

`POST /create` 请求：`{ studentId, type, stage, content, plannedTime, courseId, nextRemark, images: [] }`；响应 `Long`。

### 2.4 试听 `/edu/trial`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-030 | POST | `/create` | `edu:trial:create` | EduTrialSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-031 | PUT | `/update` | `edu:trial:update` | EduTrialSaveReqVO | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000 | — |
| API-032 | DELETE | `/delete?id=` | `edu:trial:delete` | id: Long | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000 | — |
| API-033 | GET | `/page` | `edu:trial:query` | EduTrialPageReqVO | PageResult<EduTrialRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-034 | PUT | `/finish?id=` | `edu:trial:update` | id: Long | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-035 | PUT | `/cancel?id=` | `edu:trial:update` | id: Long | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-036 | POST | `/convert` | `edu:trial:update` | EduTrialConvertReqVO | Boolean | `TRIAL_NOT_EXISTS` 1_003_003_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |

`POST /convert` 请求：

```json
{ "trialId": 7001, "orderId": 8001 }
```

响应：

```json
{ "trialId": 7001, "converted": true, "studentId": 5001, "enrollTime": "2026-03-01 10:00:00" }
```

规则/错误：`trialId` 必须属于当前租户且 `status=1 已体验`，否则 `1_003_003_001`；`orderId` 必须属于同一学员，否则 `1_003_008_000`；重复调用幂等（`converted` 已为 1 时直接返回成功）。

### 2.5 老师 `/edu/teacher`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-037 | POST | `/create` | `edu:teacher:create` | EduTeacherSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；TEACHER_REFERENCED（删除时） | — |
| API-038 | PUT | `/update` | `edu:teacher:update` | EduTeacherSaveReqVO | Boolean | `TEACHER_NOT_EXISTS` 1_003_013_000 | — |
| API-039 | DELETE | `/delete?id=` | `edu:teacher:delete` | id: Long | Boolean | `TEACHER_NOT_EXISTS` 1_003_013_000；TEACHER_REFERENCED（删除时） | — |
| API-040 | GET | `/get?id=` | `edu:teacher:query` | id: Long | EduTeacherRespVO | `TEACHER_NOT_EXISTS` 1_003_013_000 | — |
| API-041 | GET | `/page` | `edu:teacher:query` | EduTeacherPageReqVO | PageResult<EduTeacherRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-042 | GET | `/simple-list` | `edu:teacher:query` | EduTeacherSimpleReqVO（可空） | List<EduTeacherSimpleRespVO> | — | — |

### 2.6 课程 `/edu/course`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-043 | POST | `/create` | `edu:course:create` | EduCourseSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；COURSE_CODE_DUPLICATE | — |
| API-044 | PUT | `/update` | `edu:course:update` | EduCourseSaveReqVO | Boolean | `COURSE_NOT_EXISTS` 1_003_004_000 | — |
| API-045 | DELETE | `/delete?id=` | `edu:course:delete` | id: Long | Boolean | `COURSE_NOT_EXISTS` 1_003_004_000 | — |
| API-046 | GET | `/get?id=` | `edu:course:query` | id: Long | EduCourseRespVO | `COURSE_NOT_EXISTS` 1_003_004_000 | — |
| API-047 | GET | `/page` | `edu:course:query` | EduCoursePageReqVO | PageResult<EduCourseRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-048 | GET | `/simple-list` | `edu:course:query` | EduCourseSimpleReqVO（可空） | List<EduCourseSimpleRespVO> | — | — |
| API-049 | PUT | `/update-status` | `edu:course:update` | EduCourseUpdateStatusReqVO | Boolean | `COURSE_NOT_EXISTS` 1_003_004_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |

### 2.7 班级 `/edu/class`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-050 | POST | `/create` | `edu:class:create` | EduClassSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-051 | PUT | `/update` | `edu:class:update` | EduClassSaveReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000 | — |
| API-052 | DELETE | `/delete?id=` | `edu:class:delete` | id: Long | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000 | — |
| API-053 | GET | `/get?id=` | `edu:class:query` | id: Long | EduClassRespVO | `CLASS_NOT_EXISTS` 1_003_005_000 | — |
| API-054 | GET | `/page` | `edu:class:query` | EduClassPageReqVO | PageResult<EduClassRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-055 | GET | `/simple-list` | `edu:class:query` | EduClassSimpleReqVO（可空） | List<EduClassSimpleRespVO> | — | — |
| API-056 | GET | `/student-page?classId=` | `edu:class:query` | EduClassStudentPageReqVO | PageResult<EduClassStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-057 | POST | `/add-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-058 | PUT | `/remove-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-059 | POST | `/add-students` | `edu:class:update` | EduClassStudentBatchReqVO | EduClassStudentBatchRespVO | `CLASS_NOT_EXISTS` 1_003_005_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |

`POST /add-student` 请求 `{ classId, studentId, joinDate }`；错误 `1_003_005_001` 已在班、`1_003_005_002` 满员。

### 2.8 课次 `/edu/lesson`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-060 | POST | `/create` | `edu:lesson:create` | EduLessonSaveReqVO | EduLessonSaveRespVO | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-061 | PUT | `/update` | `edu:lesson:update` | EduLessonSaveReqVO | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000 | — |
| API-062 | DELETE | `/delete?id=` | `edu:lesson:delete` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000 | — |
| API-063 | GET | `/get?id=` | `edu:lesson:query` | id: Long | EduLessonRespVO | `LESSON_NOT_EXISTS` 1_003_006_000 | — |
| API-064 | GET | `/page` | `edu:lesson:query` | EduLessonPageReqVO | PageResult<EduLessonRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-065 | GET | `/calendar` | `edu:lesson:query` | EduLessonCalendarReqVO | List<EduLessonCalendarRespVO> | — | — |
| API-066 | POST | `/batch-create` | `edu:lesson:create` | EduLessonBatchCreateReqVO | EduLessonBatchCreateRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-067 | PUT | `/cancel?id=` | `edu:lesson:update` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-068 | PUT | `/reschedule` | `edu:lesson:update` | EduLessonRescheduleReqVO | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-069 | POST | `/check-conflict` | `edu:lesson:query` | EduLessonConflictReqVO | EduLessonConflictRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |

`POST /batch-create` 请求：

```json
{
  "classId": 1001,
  "teacherId": 2001,
  "classroom": "301",
  "startDate": "2026-03-01",
  "weekdays": [1, 3, 5],
  "startTime": "18:00:00",
  "endTime": "19:30:00",
  "count": 20
}
```

响应：

```json
{ "successCount": 18, "failCount": 2,
  "failures": [{ "date": "2026-03-04", "reason": "老师在该时段已有课程" }] }
```

`POST /check-conflict` 请求 `{ teacherId, classroom, lessonDate, startTime, endTime, excludeLessonId }`；响应 `{ teacherConflict: bool, classroomConflict: bool, conflicts: [{lessonId, className, startTime, endTime}] }`。

### 2.9 点名 `/edu/attendance`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-070 | GET | `/list-by-lesson?lessonId=` | `edu:attendance:query` | lessonId: Long | List<EduAttendanceRespVO> | — | — |
| API-071 | POST | `/check` | `edu:attendance:check` | EduAttendanceCheckReqVO | EduAttendanceCheckRespVO | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 单个点名 |
| API-072 | POST | `/batch-check` | `edu:attendance:check` | EduAttendanceBatchCheckReqVO | EduAttendanceBatchCheckRespVO | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 批量点名 |
| API-073 | PUT | `/update-status` | `edu:attendance:update` | EduAttendanceUpdateStatusReqVO | Boolean | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 改状态（含冲正） |
| API-074 | PUT | `/revoke` | `edu:attendance:revoke` | EduAttendanceRevokeReqVO | Boolean | `ATTENDANCE_NOT_EXISTS` 1_003_007_000；`EDU_PARAM_ERROR` 1_003_000_000 | 撤销 |
| API-075 | GET | `/page` | `edu:attendance:query` | EduAttendancePageReqVO | PageResult<EduAttendanceRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 点名记录 |
| API-076 | GET | `/student-page?studentId=` | `edu:attendance:query` | EduAttendancePageReqVO | PageResult<EduAttendanceRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 学员上课记录 |

`POST /batch-check` 请求：

```json
{
  "lessonId": 3001,
  "clientToken": "uuid-xxx",
  "items": [
    { "studentId": 5001, "status": 1 },
    { "studentId": 5002, "status": 3, "remark": "病假" }
  ]
}
```

响应：`{ lessonId, checkedCount, consumeCount, skippedCount }`。
错误：`1_003_010_003` 重复扣课（幂等命中时返回成功，不报错；仅并发冲突时报）。

`PUT /update-status` 请求：

```json
{ "id": 9001, "status": 3, "remark": "家长临时请假" }
```

响应：

```json
{ "id": 9001, "status": 3, "consumeStatus": 2, "revertedLessons": 1.0, "accountRemaining": 39.0 }
```

规则：

| 从 → 到 | 课消动作 | `consumeStatus` |
|---|---|---|
| 出勤(1) → 请假(3) | 撤销原流水（`status=2`）+ 追加 `type=2, lessons=+1` | 2 已撤销 |
| 出勤(1) → 缺勤(2) | 不冲正（都扣课），只改状态 | 1 保持 |
| 请假(3) → 出勤(1) | 追加 `type=1, lessons=-1` 补扣 | 1 已扣 |
| 任意 → 未点名(0) | 等价 `revoke`，需 `edu:attendance:revoke` | 2 已撤销 |

错误：`1_003_007_000` 记录不存在、`1_003_007_002` 状态不允许、`1_003_010_002` 账户冻结、`1_003_010_001` 余额不足（仅 `allow-negative=false` 时）。

### 2.10 课时账户 `/edu/student-course`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-077 | GET | `/list-by-student?studentId=` | `edu:account:query` | studentId: Long | List<EduStudentCourseRespVO> | — | — |
| API-078 | GET | `/get?id=` | `edu:account:query` | id: Long | EduStudentCourseRespVO | `ACCOUNT_NOT_EXISTS` 1_003_010_000 | — |
| API-079 | GET | `/page` | `edu:account:query` | EduStudentCoursePageReqVO | PageResult<EduStudentCourseRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-080 | GET | `/consume-page` | `edu:account:query` | EduLessonConsumePageReqVO | PageResult<EduLessonConsumeRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 流水分页 |
| API-081 | POST | `/adjust` | `edu:account:adjust` | EduAccountAdjustReqVO | Long（流水 id） | `ACCOUNT_NOT_EXISTS` 1_003_010_000；`EDU_PARAM_ERROR` 1_003_000_000 | 手工调整（只写流水） |
| API-082 | PUT | `/freeze?id=` | `edu:account:freeze` | id: Long | Boolean | `ACCOUNT_NOT_EXISTS` 1_003_010_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-083 | PUT | `/unfreeze?id=` | `edu:account:freeze` | id: Long | Boolean | `ACCOUNT_NOT_EXISTS` 1_003_010_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |

`POST /adjust` 请求：`{ studentCourseId, lessons, remark }`（`lessons` 有符号，`remark` 必填）；响应 `Long`（流水 ID）。
规则：只追加 `type=3` 流水并重算缓存，不改历史流水。

### 2.11 订单 `/edu/order`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-084 | POST | `/create` | `edu:order:create` | EduOrderSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-085 | PUT | `/update` | `edu:order:update` | EduOrderSaveReqVO | Boolean | `ORDER_NOT_EXISTS` 1_003_008_000 | 仅待收款/部分收款可改 |
| API-086 | DELETE | `/delete?id=` | `edu:order:delete` | id: Long | Boolean | `ORDER_NOT_EXISTS` 1_003_008_000 | 仅待收款未收款 |
| API-087 | GET | `/get?id=` | `edu:order:query` | id: Long | EduOrderRespVO | `ORDER_NOT_EXISTS` 1_003_008_000 | — |
| API-088 | GET | `/page` | `edu:order:query` | EduOrderPageReqVO | PageResult<EduOrderRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-089 | PUT | `/cancel?id=` | `edu:order:update` | id: Long | Boolean | `ORDER_NOT_EXISTS` 1_003_008_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-090 | GET | `/export` | `edu:order:export` | EduOrderPageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | — |
| API-091 | POST | `/calculate` | `edu:order:query` | EduOrderCalculateReqVO | EduOrderCalculateRespVO | `ORDER_NOT_EXISTS` 1_003_008_000；`EDU_PARAM_ERROR` 1_003_000_000 | 试算应收 |

`POST /create` 请求：

```json
{
  "studentId": 5001,
  "type": 1,
  "source": 1,
  "salespersonId": 2001,
  "dealTime": "2026-03-01 10:00:00",
  "discountAmount": 200.00,
  "remark": "",
  "internalRemark": "",
  "attachments": [],
  "clientToken": "uuid-yyy",
  "items": [
    { "itemType": 1, "refId": 101, "unitPrice": 200.00, "quantity": 40, "giftQuantity": 2, "discountAmount": 0 },
    { "itemType": 2, "refId": 501, "unitPrice": 50.00, "quantity": 1, "giftQuantity": 0, "discountAmount": 0 }
  ]
}
```

响应：`{ id, orderNo, receivableAmount }`。
错误：`1_003_004_002` 课程停用、`1_003_008_002` 金额不一致。

`PUT /update` 请求（**整单覆盖**，语义同 create 但不可改 `studentId`）：

```json
{
  "id": 8001,
  "type": 1,
  "salespersonId": 2001,
  "dealTime": "2026-03-01 10:00:00",
  "discountAmount": 300.00,
  "remark": "改折扣",
  "internalRemark": "",
  "attachments": [],
  "items": [
    { "id": 8101, "itemType": 1, "refId": 101, "unitPrice": 200.00, "quantity": 40, "giftQuantity": 2, "discountAmount": 0 },
    { "itemType": 3, "name": "教材费", "unitPrice": 100.00, "quantity": 1, "giftQuantity": 0, "discountAmount": 0 }
  ]
}
```

规则：

- 只有 `status IN (0 待收款, 1 部分收款)` 可改，否则 `1_003_008_001`。
- `items[].id` 存在=更新，缺省=新增；未出现的原明细=删除（仅当该明细未生成课时账户，否则 `1_003_008_001`）。
- 新应收不得低于已收（`paid_amount`），否则 `1_003_009_001`。
- 响应：`{ id, orderNo, receivableAmount, paidAmount, status }`。

### 2.12 收款 `/edu/payment`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-092 | POST | `/create` | `edu:payment:create` | EduPaymentSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-093 | GET | `/page` | `edu:payment:query` | EduPaymentPageReqVO | PageResult<EduPaymentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-094 | GET | `/list-by-order?orderId=` | `edu:payment:query` | orderId: Long | List<EduPaymentRespVO> | — | — |
| API-095 | GET | `/get?id=` | `edu:payment:query` | id: Long | EduPaymentRespVO | `PAYMENT_NOT_EXISTS` 1_003_009_000 | — |

`POST /create` 请求：`{ orderId, amount, method, paidTime, transactionNo, remark, clientToken }`；响应 `{ id, paymentNo, orderStatus, paidAmount }`。
错误：`1_003_009_001` 超过应收。

### 2.13 退费 `/edu/refund`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-096 | POST | `/create` | `edu:refund:create` | EduRefundSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-097 | POST | `/preview` | `edu:refund:query` | EduRefundPreviewReqVO | EduRefundPreviewRespVO | `ORDER_NOT_EXISTS` 1_003_008_000；`REFUND_LESSON_EXCEED` 1_003_009_003；`EDU_PARAM_ERROR` 1_003_000_000 | 试算可退金额 |
| API-098 | PUT | `/confirm?id=` | `edu:refund:confirm` | id: Long | Boolean | `REFUND_NOT_EXISTS` 1_003_009_004；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-099 | PUT | `/cancel?id=` | `edu:refund:cancel` | id: Long | Boolean | `REFUND_NOT_EXISTS` 1_003_009_004；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-100 | GET | `/page` | `edu:refund:query` | EduRefundPageReqVO | PageResult<EduRefundRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-101 | GET | `/get?id=` | `edu:refund:query` | id: Long | EduRefundRespVO | `REFUND_NOT_EXISTS` 1_003_009_004 | — |

`POST /preview` 请求 `{ orderId, orderItemId }`；响应 `{ remainingLessons, giftRemaining, refundableLessons, unitPrice, refundableAmount, paidAmount, refundedAmount }`。
`POST /create` 请求 `{ orderId, orderItemId, paymentId, amount, reason, refundTime, clientToken }`。
错误：`1_003_009_002` / `1_003_009_003`。

### 2.14 对账 `/edu/reconcile`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-102 | POST | `/generate` | `edu:reconcile:generate` | period: String | EduReconcileBatchRespVO | `EDU_PARAM_ERROR` 1_003_000_000 | 生成批次（按月，幂等：已有同 period 批次直接返回） |
| API-103 | GET | `/page` | `edu:reconcile:query` | EduReconcileBatchPageReqVO | PageResult<EduReconcileBatchRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-104 | GET | `/get?period=` | `edu:reconcile:query` | period: String | EduReconcileBatchRespVO | `RECONCILE_NOT_EXISTS` 1_003_011_000 | — |
| API-105 | GET | `/snapshot-page?period=` | `edu:reconcile:query` | period: String | PageResult<EduReconcileSnapshotRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-106 | PUT | `/confirm?period=` | `edu:reconcile:confirm` | period: String | Boolean | `RECONCILE_NOT_EXISTS` 1_003_011_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-107 | PUT | `/lock?period=` | `edu:reconcile:lock` | period: String | Boolean | `RECONCILE_NOT_EXISTS` 1_003_011_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-108 | GET | `/export?period=` | `edu:reconcile:export` | EduReconcileBatchPageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | — |

`POST /generate` 请求 `{ period: "2026-03" }`；响应 `{ period, accountCount, diffCount, balanceLessons }`。
错误：`1_003_011_001` 已锁定、`1_003_011_002` 有差异不能确认。

### 2.15 配置 `/edu/config` 与统计 `/edu/stat`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-109 | GET | `/edu/config/list` | `edu:config:query` | — | List<EduConfigRespVO> | — | — |
| API-110 | PUT | `/edu/config/update` | `edu:config:update` | EduConfigSaveReqVO（批量，`List` 内嵌） | Boolean | `CONFIG_KEY_NOT_EXISTS` 1_003_012_000；`EDU_PARAM_ERROR` 1_003_000_000 | — |
| API-111 | GET | `/edu/stat/overview` | `edu:stat:query` | EduStatOverviewReqVO | EduStatOverviewRespVO | — | — |
| API-112 | GET | `/edu/stat/student-trend` | `edu:stat:query` | EduStatTrendReqVO | List<EduStatStudentTrendRespVO> | — | — |
| API-113 | GET | `/edu/stat/lesson-consume` | `edu:stat:query` | EduStatTrendReqVO | List<EduStatLessonConsumeRespVO> | — | — |
| API-114 | GET | `/edu/stat/order-amount` | `edu:stat:query` | EduStatTrendReqVO | List<EduStatOrderAmountRespVO> | — | — |

`GET /edu/stat/overview` 响应 `{ studentTotal, studentNewThisMonth, classActive, lessonToday, lessonPendingCheck, orderAmountThisMonth, refundAmountThisMonth, followUpOverdue }`。

### 2.16 教育字典 `/edu/dict`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-115 | GET | `/edu/dict/type/list` | `edu:dict:query` | — | List<EduDictTypeRespVO> | — | 字典类型列表 |
| API-116 | POST | `/edu/dict/type/create` | `edu:dict:update` | EduDictTypeSaveReqVO | Long | `DICT_TYPE_NOT_EXISTS` 1_003_012_004；`EDU_PARAM_ERROR` 1_003_000_000 | 新增类型 |
| API-117 | PUT | `/edu/dict/type/update` | `edu:dict:update` | EduDictTypeSaveReqVO | Boolean | `DICT_TYPE_NOT_EXISTS` 1_003_012_004；`EDU_PARAM_ERROR` 1_003_000_000 | 修改类型 |
| API-118 | DELETE | `/edu/dict/type/delete?id=` | `edu:dict:update` | id: Long | Boolean | `DICT_TYPE_NOT_EXISTS` 1_003_012_004；`EDU_PARAM_ERROR` 1_003_000_000 | 删除（有字典项时拒绝） |
| API-119 | GET | `/edu/dict/data/list?dictType=` | `edu:dict:query` | dictType: String | List<EduDictDataRespVO> | — | 按类型取字典项（前端下拉用） |
| API-120 | POST | `/edu/dict/data/create` | `edu:dict:update` | EduDictDataSaveReqVO | Long | `DICT_TYPE_NOT_EXISTS` 1_003_012_004；`EDU_PARAM_ERROR` 1_003_000_000 | 新增项 |
| API-121 | PUT | `/edu/dict/data/update` | `edu:dict:update` | EduDictDataSaveReqVO | Boolean | `DICT_TYPE_NOT_EXISTS` 1_003_012_004；`EDU_PARAM_ERROR` 1_003_000_000 | 修改项 |
| API-122 | DELETE | `/edu/dict/data/delete?id=` | `edu:dict:update` | id: Long | Boolean | `DICT_TYPE_NOT_EXISTS` 1_003_012_004；`EDU_PARAM_ERROR` 1_003_000_000 | 删除（被引用时只能停用） |

`GET /edu/dict/data/list` 响应：`[{ value, label, colorType, cssClass, sort, status }]`，只返回 `status=0` 的项（管理页传 `includeDisabled=true` 才返回停用项）。
错误：`1_003_012_000` 类型不存在、`1_003_012_003` 字典项被引用不能删除。

### 2.17 租户开通初始化 `/edu/tenant`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-123 | POST | `/edu/tenant/init` | `edu:config:update` | — | EduTenantInitRespVO | `EDU_PARAM_ERROR` 1_003_000_000 | 幂等初始化当前租户（角色/授权/配置/字典） |
| API-124 | GET | `/edu/tenant/init-status` | `edu:config:query` | — | EduTenantInitStatusRespVO | — | 查询初始化状态 |

`POST /edu/tenant/init` 请求体为空（租户由 `tenant-id` 头决定）；响应：

```json
{
  "tenantId": 1,
  "roleCreated": 5,
  "roleSkipped": 0,
  "configCreated": 17,
  "configSkipped": 0,
  "dictTypeCreated": 8,
  "dictItemCreated": 54,
  "initialized": true
}
```

规则：重复执行返回 `roleSkipped/configSkipped` 等于已存在数量，`created` 为 0；**不会覆盖租户已改过的配置值**。详见 `design/07-tenant-provisioning.md`。

### 2.18 运营视图 `/edu/account`、`/edu/lesson`

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-125 | GET | `/edu/account/negative-page` | `edu:account:query` | EduAccountNegativePageReqVO | PageResult<EduAccountNegativeRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 欠课时学员清单（`FR-01`） |
| API-126 | GET | `/edu/account/negative-export` | `edu:student:export` | EduAccountNegativePageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | 欠课时清单导出 |
| API-127 | GET | `/edu/lesson/conflict-today` | `edu:lesson:query` | EduLessonConflictTodayReqVO | List<EduLessonConflictTodayRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 今日冲突课次（`FR-02`） |

`EduAccountNegativePageReqVO`：`studentName`、`mobile`、`trackUserId`、`pageNo`、`pageSize`；固定条件 `remaining_lessons < 0 AND status = 1`，按 `remaining_lessons` 升序、`negative_since` 升序。

`EduAccountNegativeRespVO`：`studentId`、`studentName`、`guardianName`、`mobile`（按 `requirements/04-field-spec.md` §19 脱敏）、`remainingLessons`、`lastConsumeDate`、`negativeSince`、`trackUserName`。

`EduLessonConflictTodayReqVO`：`date`（默认今天）；`EduLessonConflictTodayRespVO`：`lessonId`、`date`、`startTime`、`endTime`、`teacherName`、`classroom`、`className`、`conflictLessonId`、`conflictClassName`、`handleStatus`（0 未处理 / 1 已合班 / 2 已调课 / 3 已知情）。

`handleStatus` 由课次状态推导：原课次已取消且有同班新时间课次 = `2 已调课`；已取消且无新课次 = `1 已合班`；其余 = `0 未处理`。「已知情」需要落库，本期不提供，登记为 P1 待办。

## 3. 响应 VO 关键字段

`StudentRespVO`：`id, studentNo, name, gender, birthday, mobile, avatar, school, grade, address, idCard, source, intentionLevel, status, trackUserId, trackUserName, learningManagerId, firstTrackTime, lastTrackTime, nextTrackTime, enrollTime, tags, remark, points, createTime, accountSummary（remainingLessons 合计）, guardians[]`

`OrderRespVO`：`id, orderNo, studentId, studentName, type, source, status, totalAmount, discountAmount, receivableAmount, paidAmount, refundAmount, salespersonId, salespersonName, dealTime, remark, internalRemark（需 edu:order:internal）, attachments（需 edu:order:attachment）, items[], payments[], createTime`

`AccountRespVO`：`id, studentId, studentName, courseId, courseName, purchasedLessons, giftLessons, consumedLessons, refundedLessons, expiredLessons, remainingLessons, validFrom, validTo, deductMode, unitPrice, status, createTime`（`unitPrice` 需 `edu:account:query` + `edu:order:internal`）

`EduLessonSaveRespVO`（`API-060` / `API-061` / `API-068` 的出参）：`id, conflictWarnings[]`。`conflictWarnings` 元素为 `{type: teacher|classroom, lessonId, conflictDate, startTime, endTime, teacherId|classroom, name}`；`lesson.conflict.mode=all_warn`（默认）时数组非空但保存成功，`all_hard` / `teacher_hard` 命中时改为抛 `LESSON_TEACHER_CONFLICT` 1_003_006_001（D-09）。

## 4. 接口层校验清单

每个写接口必须校验：

1. 关联实体存在且属于当前租户（框架自动过滤，找不即 404 语义）
2. 关联实体状态允许该操作（课程启用、订单未取消、账户未冻结）
3. 数值边界（金额 > 0、课时 ≥ 0、数量 > 0）
4. 权限注解存在
5. 幂等键（创建类）

## 5. 与前端契约的约定

- 枚举值前端用字典或本地常量表映射，后端不返回中文标签（除 `xxxName` 字段）。
- 分页默认 `pageSize=10`，页面提供 10/20/50，最大 200。
- 所有 `DELETE` 用 query 参数传 id，不用 body。
- 列表接口不返回大字段（`images`、`attachments`、`snapshot` 只在详情返回）。
