# 07 老师 · 设计

> 多租户口径：一个校区 = 一个租户（D-02）。本模块所有表继承 `TenantBaseDO`，由 `TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；无校区字段。

## 1. 表设计

### TBL-14 `edu_teacher`

- 说明：老师
- 主键：`id` bigint 自增
- 多租户字段：`tenant_id` bigint NOT NULL DEFAULT 0（继承 `TenantBaseDO`）
- 校区字段：无（一校区 = 一个租户，D-02）
- DO：`TeacherDO extends TenantBaseDO`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `user_id` | `bigint` | NO | `NULL` | 关联系统用户，非空且租户内唯一（身份信息读 system_users） |
| `entry_date` | `date` | YES | `NULL` | 入职日期 |
| `teacher_level` | `tinyint` | NO | `1` | 教师级别：1初级 2中级 3高级 |
| `teach_course_ids` | `varchar(500)` | YES | `NULL` | 可授课程 id，逗号分隔 |
| `fee_standard` | `decimal(12,2)` | NO | `0.00` | 课时费标准 |
| `settle_method` | `tinyint` | NO | `1` | 结算方式：1按课时 2按月 |
| `subject` | `varchar(100)` | YES | `NULL` | 科目（字典 edu_subject，多选逗号分隔） |
| `intro` | `varchar(500)` | YES | `NULL` | 简介 |
| `sort` | `int` | NO | `0` | 排序 |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

| 类型 | 索引名 | 列 |
|---|---|---|
| 主键 | `PRIMARY` | `id` |
| 唯一 | `uk_tenant_user` | `tenant_id`, `user_id` |
| 普通 | `idx_tenant_status` | `tenant_id`, `status` |

## 2. 接口契约

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 | 说明 |
|---|---|---|---|---|---|---|---|
| API-084 | POST | `/admin-api/edu/teacher/create` | `edu:teacher:create` | EduTeacherSaveReqVO | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；TEACHER_REFERENCED（删除时） | 老师新增 |
| API-085 | PUT | `/admin-api/edu/teacher/update` | `edu:teacher:update` | EduTeacherSaveReqVO | Boolean | `TEACHER_NOT_EXISTS` 1_003_013_000 | 老师修改 |
| API-086 | DELETE | `/admin-api/edu/teacher/delete?id=` | `edu:teacher:delete` | id: Long | Boolean | `TEACHER_NOT_EXISTS` 1_003_013_000；TEACHER_REFERENCED（删除时） | 老师删除 |
| API-087 | GET | `/admin-api/edu/teacher/get?id=` | `edu:teacher:query` | id: Long | EduTeacherRespVO | `TEACHER_NOT_EXISTS` 1_003_013_000 | 老师查询详情 |
| API-088 | GET | `/admin-api/edu/teacher/page` | `edu:teacher:query` | EduTeacherPageReqVO | PageResult<EduTeacherRespVO> | `EDU_PARAM_ERROR` 1_003_000_000 | 老师分页查询 |
| API-089 | GET | `/admin-api/edu/teacher/simple-list` | `edu:teacher:query` | EduTeacherSimpleReqVO（可空） | List<EduTeacherSimpleRespVO> | 无业务错误码（参数校验失败返回 `EDU_PARAM_ERROR` 1_003_000_000） | 老师下拉列表 |
| API-090 | GET | `/admin-api/edu/teacher-available/list?teacherId=` | `edu:teacher:query` | teacherId: Long | List<EduTeacherAvailableRespVO> | `TEACHER_NOT_EXISTS` 1_003_013_000 | 老师可约时间列表 |
| API-091 | POST | `/admin-api/edu/teacher-available/save` | `edu:teacher:update` | EduTeacherAvailableSaveReqVO | Boolean | `TEACHER_NOT_EXISTS` 1_003_013_000；`EDU_PARAM_ERROR` 1_003_000_000 | 保存老师可约时间（全量覆盖） |

约定：`@Valid` 校验失败统一返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口都必须带 `@PreAuthorize("@ss.hasPermission('...')")`。

## 3. 状态机

### 3.1 老师 `edu_teacher.status`

| 状态值 | 名称 | 可迁移到 | 触发动作 |
|---|---|---|---|
| 0 | 启用 | 1 | 停用（同时停用系统用户） |
| 1 | 停用 | 0 | 启用（需系统用户未离职） |

## 4. 与其他模块的约束

- M3 + v4.1 修正 1：`user_id` 非空且唯一，`name/mobile/gender/avatar` 四列从老师表移除，身份信息统一读 `system_users`；迁移见 `MIGRATION-NOTES.md` M3。
