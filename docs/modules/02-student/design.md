# 02 学员 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-03 `edu_student`

- 说明：学员（线索同表，D-01）
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`StudentDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(50)` | NO | `NULL` | 姓名 |
| `gender` | `tinyint` | NO | `0` | 性别：0未知 1男 2女 |
| `birthday` | `date` | YES | `NULL` | 生日 |
| `mobile` | `varchar(20)` | YES | `NULL` | 手机号 |
| `avatar` | `varchar(512)` | YES | `NULL` | 头像 |
| `school` | `varchar(100)` | YES | `NULL` | 就读学校 |
| `grade` | `varchar(50)` | YES | `NULL` | 就读年级（字典 edu_grade） |
| `address` | `varchar(200)` | YES | `NULL` | 家庭住址 |
| `id_card` | `varchar(32)` | YES | `NULL` | 身份证号 |
| `source` | `varchar(50)` | YES | `NULL` | 来源（字典 edu_student_source） |
| `intention_level` | `varchar(20)` | YES | `NULL` | 意向级别（字典 edu_intention_level） |
| `status` | `tinyint` | NO | `1` | 状态：1潜在 2已报名 3已结课 4已退费 5已流失 |
| `track_user_id` | `bigint` | YES | `NULL` | 跟进人（system_users.id） |
| `learning_manager_id` | `bigint` | YES | `NULL` | 学管师（system_users.id） |
| `first_track_time` | `datetime` | YES | `NULL` | 首次跟进时间 |
| `last_track_time` | `datetime` | YES | `NULL` | 最近跟进时间 |
| `next_track_time` | `datetime` | YES | `NULL` | 下次跟进时间 |
| `enroll_time` | `datetime` | YES | `NULL` | 首次报名时间 |
| `tags` | `varchar(200)` | YES | `NULL` | 标签，逗号分隔 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `points` | `int` | NO | `0` | 积分（P1 启用） |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 普通 | `idx_tenant_mobile` | `tenant_id`, `mobile` |
| 普通 | `idx_tenant_status_track` | `tenant_id`, `status`, `track_user_id` |
| 普通 | `idx_tenant_next_track` | `tenant_id`, `next_track_time` |
| 普通 | `idx_tenant_create_time` | `tenant_id`, `create_time` |

### TBL-04 `edu_student_guardian`

- 说明：学员监护人
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`StudentGuardianDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `name` | `varchar(50)` | NO | `NULL` | 监护人姓名 |
| `relation` | `varchar(20)` | NO | `NULL` | 关系（字典 edu_guardian_relation） |
| `mobile` | `varchar(20)` | NO | `NULL` | 手机号 |
| `is_primary` | `bit(1)` | NO | `b'0'` | 是否主联系人 |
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
| 普通 | `idx_tenant_student` | `tenant_id`, `student_id` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-020 | POST | `/admin-api/edu/student/create` | `edu:student:create` | EduStudentSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；STUDENT_NO_DUPLICATE / STUDENT_MOBILE_DUPLICATE | 新建学员 |
| API-021 | PUT | `/admin-api/edu/student/update` | `edu:student:update` | EduStudentSaveReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000 | 修改 |
| API-022 | DELETE | `/admin-api/edu/student/delete?id=` | `edu:student:delete` | id: Long | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000 | 删除（校验账户） |
| API-023 | DELETE | `/admin-api/edu/student/delete-list?ids=` | `edu:student:delete` | ids: Long[] | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000 | 批量删除 |
| API-024 | GET | `/admin-api/edu/student/get?id=` | `edu:student:query` | id: Long | EduStudentRespVO | `STUDENT_NOT_EXISTS` 1_003_001_000 | 详情 |
| API-025 | GET | `/admin-api/edu/student/page` | `edu:student:query` | EduStudentPageReqVO | PageResult<EduStudentRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 分页 |
| API-026 | GET | `/admin-api/edu/student/simple-list` | `edu:student:query` | EduStudentSimpleReqVO（可空） | List<EduStudentSimpleRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 下拉（id+name+studentNo） |
| API-027 | PUT | `/admin-api/edu/student/update-status` | `edu:student:status` | EduStudentUpdateStatusReqVO | Boolean | `STUDENT_NOT_EXISTS` 1_003_001_000；`EDU_PARAM_ERROR` 1_003_000_000 | 标记流失/结课（受状态机约束） |
| API-028 | GET | `/admin-api/edu/student/check-mobile?mobile=` | `edu:student:query` | mobile: String | Boolean | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 查重 |
| API-029 | GET | `/admin-api/edu/student/export` | `edu:student:export` | EduStudentPageReqVO | void（Excel 流） | `EXPORT_ROWS_EXCEED` 1_003_012_002 | 导出 |
| API-030 | GET | `/admin-api/edu/student/get-import-template` | `edu:student:import` | 无请求参数 | void（Excel 流） | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 模板 |
| API-031 | POST | `/admin-api/edu/student/import` | `edu:student:import` | MultipartFile file | EduStudentImportRespVO | `IMPORT_ROW_ERROR` 1_003_012_001 | 导入 |
| API-032 | GET | `/admin-api/edu/student-guardian/list?studentId=` | `edu:student:query` | studentId: Long | List<EduStudentGuardianRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 监护人列表查询 |
| API-033 | POST | `/admin-api/edu/student-guardian/create` | `edu:student:update` | EduStudentGuardianSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000 | 监护人新增 |
| API-034 | PUT | `/admin-api/edu/student-guardian/update` | `edu:student:update` | EduStudentGuardianSaveReqVO | Boolean | `GUARDIAN_NOT_EXISTS` 1_003_001_010 | 监护人修改 |
| API-035 | DELETE | `/admin-api/edu/student-guardian/delete?id=` | `edu:student:update` | id: Long | Boolean | `GUARDIAN_NOT_EXISTS` 1_003_001_010 | 监护人删除 |
| API-036 | PUT | `/admin-api/edu/student-guardian/set-primary?id=` | `edu:student:update` | id: Long | Boolean | `GUARDIAN_NOT_EXISTS` 1_003_001_010；`EDU_PARAM_ERROR` 1_003_000_000 | 监护人set-primary |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 学员 `edu_student.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 1 | 潜在（线索） | 2 / 5 | 报名成功 / 标记流失 |
| 2 | 已报名 | 3 / 4 / 5 | 结课 / 全部退费 / 标记流失 |
| 3 | 已结课 | — | 终态 |
| 4 | 已退费 | 2 | 重新报名 |
| 5 | 已流失 | 2 | 重新报名 |

迁移由 `EduStudentServiceImpl#updateStatus` 单点校验，非法迁移返回 `STUDENT_STATUS_INVALID`；`2 → 4` 仅在 08 模块退费完成后由事件之外的显式调用触发（本轮为同步调用，见 D-13）。

## 4. 与其他模块的约束

- 学员编号已定（D-19 / OP-01 关闭）：不设业务编号，`edu_student` 不含 `student_no` 字段与唯一键；对外显示姓名 + 手机号后 4 位。
- 敏感字段定义见 `cross/02-permissions.md` 的字段级权限一节。

## 5. 学员编号（已定：不设业务编号）

Jonny 2026-11-30 定案（D-19，`OP-01` 关闭）：学员不设业务编号。

| 项 | 口径 |
|---|---|
| 业务编号字段 | 不设：`edu_student` 无 `student_no` 列，也无对应唯一键 |
| 列表 / 详情 / 打印 | 显示 `name` + `mobile` 后 4 位，例如「王小明 8821」 |
| 导出 | 姓名 + 手机号后 4 位 + 主键 `id`（便于客服定位） |
| 查重 | 姓名 + 手机号；完全重复返回 `STUDENT_MOBILE_DUPLICATE` 1_003_001_002 |
| 取号服务 | 不实现：不建序列表、不建取号任务、不新增编号配置项 |

**不设编号的理由**：备选的带编号方案（`S` + 6 位、年份 + 4 位）需要序列表、年度耗尽处理与改规则回溯策略，收益只是可口头念；`edu-erp`（73★）与 `StudyAppt`（411★）实测都不做业务编号，识别靠姓名 + 家长手机号。
