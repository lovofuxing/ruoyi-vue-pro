# 10 · 数据表规格（`TBL-01` – `TBL-22`）

本文件是 22 张表的**逐字段规格**，与 `design/sql/V1__edu_schema.sql` 一一对应（表顺序、字段顺序、默认值、索引全部由该脚本机械提取，不是手抄）。改表必须先改本文件与 V1 脚本，两者不一致视为设计缺陷。

口径：

- **多租户字段**：22 张表**全部**有 `tenant_id bigint NOT NULL DEFAULT 0`，DO 全部 `extends TenantBaseDO`，`TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；没有全局表、没有 `@TenantIgnore` 例外（D-02）。
- **校区字段**：**不存在**。一个校区 = 一个租户，表里没有 `campus_id` / `school_id`（D-02）。
- **索引**：唯一索引一律以 `tenant_id` 开头；`deleted` 逻辑删除列不参与唯一键（`deleted` 为 `bit(1)`，唯一键用业务键 + 生成列方案见 §0.1）。
- 字段说明列即 SQL 的 `COMMENT`，与 `requirements/04-field-spec.md` 的字段清单逐项对应（对照表见文末）。
- 金额 `decimal(12,2)`，课时 `decimal(8,1)`；不建物理外键（D-07）。

## 0.1 唯一键与逻辑删除的冲突处理

`edu_attendance` 需要「同一点名只允许一条有效扣课流水」，但逻辑删除会把旧行留下。做法：加生成列 `active_attendance_id bigint GENERATED ALWAYS AS (if(\`status\` = 1, \`attendance_id\`, NULL)) STORED`，唯一键建在 `(tenant_id, active_attendance_id, type)` 上。撤销后生成列为 NULL，MySQL 唯一索引允许多个 NULL，因此可以合法追加补扣流水，而**同一点名的两条有效扣课在库层就被拒绝**。


## TBL-01 `edu_student`（学员）

- PRD 字段清单：`requirements/04-field-spec.md` §1
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：29；索引数：6

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `student_no` | `varchar(32)` | NO | — | 学员编号，租户内唯一 |
| `name` | `varchar(50)` | NO | — | 姓名 |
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

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_student_no` (`tenant_id`, `student_no`)`
- `KEY `idx_tenant_mobile` (`tenant_id`, `mobile`)`
- `KEY `idx_tenant_status_track` (`tenant_id`, `status`, `track_user_id`)`
- `KEY `idx_tenant_next_track` (`tenant_id`, `next_track_time`)`
- `KEY `idx_tenant_create_time` (`tenant_id`, `create_time`)`

## TBL-02 `edu_student_guardian`（学员监护人）

- PRD 字段清单：`requirements/04-field-spec.md` §2
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：13；索引数：2

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `name` | `varchar(50)` | NO | — | 监护人姓名 |
| `relation` | `varchar(20)` | NO | — | 关系（字典 edu_guardian_relation） |
| `mobile` | `varchar(20)` | NO | — | 手机号 |
| `is_primary` | `bit(1)` | NO | `b'0'` | 是否主联系人 |
| `remark` | `varchar(200)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`

## TBL-03 `edu_follow_up`（跟进记录）

- PRD 字段清单：`requirements/04-field-spec.md` §3
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：18；索引数：3

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `type` | `varchar(20)` | NO | — | 跟进方式（字典 edu_follow_type） |
| `stage` | `varchar(20)` | YES | `NULL` | 跟进阶段（字典 edu_follow_stage） |
| `content` | `varchar(1000)` | YES | `NULL` | 沟通内容 |
| `planned_time` | `datetime` | YES | `NULL` | 计划下次跟进时间 |
| `finish_time` | `datetime` | YES | `NULL` | 完成时间 |
| `status` | `tinyint` | NO | `0` | 状态：0待跟进 1已完成 2已取消 |
| `track_user_id` | `bigint` | YES | `NULL` | 跟进人 |
| `course_id` | `bigint` | YES | `NULL` | 关联课程 |
| `next_remark` | `varchar(500)` | YES | `NULL` | 下次跟进备注 |
| `images` | `varchar(2000)` | YES | `NULL` | 图片 JSON 数组 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_student_time` (`tenant_id`, `student_id`, `create_time`)`
- `KEY `idx_tenant_status_plan` (`tenant_id`, `status`, `planned_time`)`

## TBL-04 `edu_trial`（试听）

- PRD 字段清单：`requirements/04-field-spec.md` §4
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：18；索引数：4

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `course_id` | `bigint` | NO | — | 试听课程 |
| `class_id` | `bigint` | YES | `NULL` | 试听班级 |
| `lesson_id` | `bigint` | YES | `NULL` | 关联课次 |
| `trial_date` | `date` | NO | — | 试听日期 |
| `start_time` | `time` | NO | — | 开始时间 |
| `end_time` | `time` | NO | — | 结束时间 |
| `teacher_id` | `bigint` | YES | `NULL` | 试听老师 |
| `status` | `tinyint` | NO | `0` | 状态：0已预约 1已体验 2已过期 3已取消 |
| `converted` | `bit(1)` | NO | `b'0'` | 是否转化报名 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`
- `KEY `idx_tenant_date` (`tenant_id`, `trial_date`)`
- `KEY `idx_tenant_status` (`tenant_id`, `status`)`

## TBL-05 `edu_teacher`（老师）

- PRD 字段清单：`requirements/04-field-spec.md` §5
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：16；索引数：3

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `user_id` | `bigint` | YES | `NULL` | 关联系统用户 |
| `name` | `varchar(50)` | NO | — | 姓名 |
| `mobile` | `varchar(20)` | NO | — | 手机号 |
| `gender` | `tinyint` | NO | `0` | 性别：0未知 1男 2女 |
| `avatar` | `varchar(512)` | YES | `NULL` | 头像 |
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

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_user` (`tenant_id`, `user_id`)`
- `KEY `idx_tenant_status` (`tenant_id`, `status`)`

## TBL-06 `edu_course`（课程）

- PRD 字段清单：`requirements/04-field-spec.md` §6
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：18；索引数：3

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `name` | `varchar(100)` | NO | — | 课程名称 |
| `code` | `varchar(50)` | YES | `NULL` | 课程编码，租户内唯一 |
| `class_type` | `tinyint` | NO | `2` | 班型：1一对一 2班课 |
| `deduct_mode` | `tinyint` | NO | `1` | 扣课方式：1按课时 2按天 |
| `total_lessons` | `decimal(6,1)` | NO | `0.0` | 标准总课时 |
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

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_code` (`tenant_id`, `code`)`
- `KEY `idx_tenant_status` (`tenant_id`, `status`)`

## TBL-07 `edu_class`（班级）

- PRD 字段清单：`requirements/04-field-spec.md` §7
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：15；索引数：3

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `course_id` | `bigint` | NO | — | 课程编号 |
| `name` | `varchar(100)` | NO | — | 班级名称 |
| `teacher_id` | `bigint` | YES | `NULL` | 班主任/授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `capacity` | `int` | NO | `20` | 容量 |
| `planned_start_date` | `date` | YES | `NULL` | 计划开班日期 |
| `planned_end_date` | `date` | YES | `NULL` | 计划结班日期 |
| `status` | `tinyint` | NO | `0` | 状态：0招生中 1开课中 2已结课 3已取消 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_course` (`tenant_id`, `course_id`)`
- `KEY `idx_tenant_status` (`tenant_id`, `status`)`

## TBL-08 `edu_class_student`（班级学员）

- PRD 字段清单：`requirements/04-field-spec.md` §7
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：12；索引数：3

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `class_id` | `bigint` | NO | — | 班级编号 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `join_date` | `date` | NO | — | 入班日期 |
| `quit_date` | `date` | YES | `NULL` | 退班/转班日期 |
| `status` | `tinyint` | NO | `1` | 状态：1在读 2已转班 3已退班 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_class_student` (`tenant_id`, `class_id`, `student_id`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`

## TBL-09 `edu_lesson`（课次）

- PRD 字段清单：`requirements/04-field-spec.md` §8
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：18；索引数：4

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `class_id` | `bigint` | NO | — | 班级编号 |
| `course_id` | `bigint` | NO | — | 课程编号（冗余） |
| `teacher_id` | `bigint` | YES | `NULL` | 授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `lesson_date` | `date` | NO | — | 上课日期 |
| `start_time` | `time` | NO | — | 开始时间 |
| `end_time` | `time` | NO | — | 结束时间 |
| `seq_no` | `int` | YES | `NULL` | 第几次课 |
| `status` | `tinyint` | NO | `0` | 状态：0待上课 1已上课 2已取消 3已调课 |
| `source` | `tinyint` | NO | `1` | 来源：1手工 2批量 3调课 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_class_date` (`tenant_id`, `class_id`, `lesson_date`)`
- `KEY `idx_tenant_teacher_date` (`tenant_id`, `teacher_id`, `lesson_date`)`
- `KEY `idx_tenant_date_status` (`tenant_id`, `lesson_date`, `status`)`

## TBL-10 `edu_attendance`（点名）

- PRD 字段清单：`requirements/04-field-spec.md` §9
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：16；索引数：4

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `lesson_id` | `bigint` | NO | — | 课次编号 |
| `class_id` | `bigint` | NO | — | 班级编号（冗余） |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `status` | `tinyint` | NO | `0` | 状态：0未点名 1出勤 2缺勤 3请假 4补课 |
| `check_time` | `datetime` | YES | `NULL` | 点名时间 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `source` | `tinyint` | NO | `1` | 来源：1老师 2前台 3导入 |
| `consume_status` | `tinyint` | NO | `0` | 课消状态：0未扣 1已扣 2已撤销 |
| `remark` | `varchar(200)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_lesson_student` (`tenant_id`, `lesson_id`, `student_id`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`
- `KEY `idx_tenant_class` (`tenant_id`, `class_id`)`

## TBL-11 `edu_student_course`（学员课时账户）

- PRD 字段清单：`requirements/04-field-spec.md` §10
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：24；索引数：5

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `course_id` | `bigint` | NO | — | 课程编号 |
| `order_id` | `bigint` | NO | — | 来源订单 |
| `order_item_id` | `bigint` | NO | — | 来源订单明细 |
| `purchased_lessons` | `decimal(8,1)` | NO | `0.0` | 购买课时 |
| `gift_lessons` | `decimal(8,1)` | NO | `0.0` | 赠送课时 |
| `consumed_lessons` | `decimal(8,1)` | NO | `0.0` | 已消耗课时 |
| `refunded_lessons` | `decimal(8,1)` | NO | `0.0` | 退费作废课时 |
| `expired_lessons` | `decimal(8,1)` | NO | `0.0` | 过期作废课时 |
| `remaining_lessons` | `decimal(8,1)` | NO | `0.0` | 剩余课时 |
| `negative_since` | `date` | YES | `NULL` | 首次转负日期，余额回正时清空（`FR-01` 欠课时清单用） |
| `valid_from` | `date` | YES | `NULL` | 有效期起 |
| `valid_to` | `date` | YES | `NULL` | 有效期止，空=永久 |
| `deduct_mode` | `tinyint` | NO | `1` | 扣课方式：1按课时 2按天 |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 实付单价 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已耗尽 3已过期 4已退 5冻结 |
| `version` | `int` | NO | `0` | 乐观锁版本 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`
- `KEY `idx_tenant_order` (`tenant_id`, `order_id`)`
- `KEY `idx_tenant_valid_to` (`tenant_id`, `valid_to`, `status`)`
- `KEY `idx_tenant_remaining` (`tenant_id`, `remaining_lessons`)`

## TBL-12 `edu_lesson_consume`（课消流水）

- PRD 字段清单：`requirements/04-field-spec.md` §11
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：23；索引数：5

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `student_course_id` | `bigint` | NO | — | 课时账户编号 |
| `student_id` | `bigint` | NO | — | 学员编号（冗余） |
| `course_id` | `bigint` | NO | — | 课程编号（冗余） |
| `class_id` | `bigint` | YES | `NULL` | 班级编号 |
| `lesson_id` | `bigint` | YES | `NULL` | 课次编号 |
| `attendance_id` | `bigint` | YES | `NULL` | 点名编号 |
| `type` | `tinyint` | NO | — | 类型：0购买 1上课扣减 2撤销 3调整 4赠送 5退费 6过期 |
| `lessons` | `decimal(8,1)` | NO | — | 变动课时，有符号：增为正、扣为负 |
| `before_lessons` | `decimal(8,1)` | NO | — | 变动前余额 |
| `after_lessons` | `decimal(8,1)` | NO | — | 变动后余额 |
| `occurred_time` | `datetime` | NO | — | 发生时间 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `revoke_of_id` | `bigint` | YES | `NULL` | 被撤销的原流水编号 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2已撤销 |
| `active_attendance_id` | `bigint` | YES | 生成列 | 有效行点名ID：仅 status=1 时等于 attendance_id，用于部分唯一 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_active_attendance_type` (`tenant_id`, `active_attendance_id`, `type`)`
- `KEY `idx_tenant_account_time` (`tenant_id`, `student_course_id`, `occurred_time`)`
- `KEY `idx_tenant_student_time` (`tenant_id`, `student_id`, `occurred_time`)`
- `KEY `idx_tenant_type_time` (`tenant_id`, `type`, `occurred_time`)`

## TBL-13 `edu_order`（订单）

- PRD 字段清单：`requirements/04-field-spec.md` §12
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：23；索引数：5

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `order_no` | `varchar(32)` | NO | — | 订单号，租户内唯一 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `type` | `tinyint` | NO | `1` | 类型：1新报 2续费 3办卡 4物品 5费用 |
| `source` | `tinyint` | NO | `1` | 来源：1前台 2导入 3其他 |
| `status` | `tinyint` | NO | `0` | 状态：0待收款 1部分收款 2已收款 3部分退费 4已退费 5已取消 |
| `total_amount` | `decimal(12,2)` | NO | `0.00` | 明细合计 |
| `discount_amount` | `decimal(12,2)` | NO | `0.00` | 整单折扣 |
| `receivable_amount` | `decimal(12,2)` | NO | `0.00` | 应收金额 |
| `paid_amount` | `decimal(12,2)` | NO | `0.00` | 已收金额 |
| `refund_amount` | `decimal(12,2)` | NO | `0.00` | 已退金额 |
| `salesperson_id` | `bigint` | YES | `NULL` | 业绩归属人 |
| `deal_time` | `datetime` | NO | — | 成交时间 |
| `remark` | `varchar(500)` | YES | `NULL` | 对外备注 |
| `internal_remark` | `varchar(500)` | YES | `NULL` | 对内备注 |
| `attachments` | `varchar(2000)` | YES | `NULL` | 附件 JSON 数组 |
| `client_token` | `varchar(64)` | YES | `NULL` | 幂等键 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_order_no` (`tenant_id`, `order_no`)`
- `UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`
- `KEY `idx_tenant_status_time` (`tenant_id`, `status`, `deal_time`)`

## TBL-14 `edu_order_item`（订单明细）

- PRD 字段清单：`requirements/04-field-spec.md` §12
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：20；索引数：2

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `order_id` | `bigint` | NO | — | 订单编号 |
| `item_type` | `tinyint` | NO | `1` | 类型：1课程 2物品 3费用 4套餐 5储值卡 |
| `ref_id` | `bigint` | YES | `NULL` | 课程/物品编号 |
| `name` | `varchar(100)` | NO | — | 名称快照 |
| `unit_price` | `decimal(12,2)` | NO | `0.00` | 单价 |
| `quantity` | `decimal(10,2)` | NO | `0.00` | 数量（课程=课时数） |
| `gift_quantity` | `decimal(10,2)` | NO | `0.00` | 赠送数量 |
| `discount_amount` | `decimal(12,2)` | NO | `0.00` | 明细折扣 |
| `amount` | `decimal(12,2)` | NO | `0.00` | 金额=单价×数量−折扣 |
| `deduct_mode` | `tinyint` | YES | `NULL` | 扣课方式快照 |
| `valid_from` | `date` | YES | `NULL` | 有效期起 |
| `valid_to` | `date` | YES | `NULL` | 有效期止 |
| `snapshot` | `varchar(1000)` | YES | `NULL` | 商品快照 JSON |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_order` (`tenant_id`, `order_id`)`

## TBL-15 `edu_payment`（收款）

- PRD 字段清单：`requirements/04-field-spec.md` §13
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：18；索引数：5

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `payment_no` | `varchar(32)` | NO | — | 收款单号 |
| `order_id` | `bigint` | NO | — | 订单编号 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `amount` | `decimal(12,2)` | NO | — | 收款金额 |
| `method` | `tinyint` | NO | `1` | 方式：1现金 2微信 3支付宝 4POS 5银行转账 6其他 |
| `paid_time` | `datetime` | NO | — | 到账时间 |
| `operator_id` | `bigint` | YES | `NULL` | 经办人 |
| `status` | `tinyint` | NO | `1` | 状态：1有效 2部分退款 3全额退款 |
| `transaction_no` | `varchar(64)` | YES | `NULL` | 外部流水号 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `client_token` | `varchar(64)` | YES | `NULL` | 幂等键 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_payment_no` (`tenant_id`, `payment_no`)`
- `UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`)`
- `KEY `idx_tenant_order` (`tenant_id`, `order_id`)`
- `KEY `idx_tenant_paid_time` (`tenant_id`, `paid_time`)`

## TBL-16 `edu_refund`（退费）

- PRD 字段清单：`requirements/04-field-spec.md` §13
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：18；索引数：5

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `refund_no` | `varchar(32)` | NO | — | 退费单号 |
| `order_id` | `bigint` | NO | — | 订单编号 |
| `payment_id` | `bigint` | YES | `NULL` | 原收款编号 |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `amount` | `decimal(12,2)` | NO | — | 退费金额 |
| `lessons` | `decimal(8,1)` | NO | `0.0` | 冲减课时 |
| `reason` | `varchar(500)` | NO | — | 退费原因 |
| `refund_time` | `datetime` | NO | — | 退费时间 |
| `operator_id` | `bigint` | YES | `NULL` | 经办人 |
| `status` | `tinyint` | NO | `1` | 状态：0待确认 1已退款 2已撤销 |
| `client_token` | `varchar(64)` | YES | `NULL` | 幂等键 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_refund_no` (`tenant_id`, `refund_no`)`
- `UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`)`
- `KEY `idx_tenant_order` (`tenant_id`, `order_id`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`

## TBL-17 `edu_reconcile_batch`（课时对账批次）

- PRD 字段清单：`requirements/04-field-spec.md` §14
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：15；索引数：2

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `period` | `char(7)` | NO | — | 月份 yyyy-MM |
| `status` | `tinyint` | NO | `0` | 状态：0已生成 1已确认 2已锁定 |
| `account_count` | `int` | NO | `0` | 账户数 |
| `diff_count` | `int` | NO | `0` | 差异账户数 |
| `balance_lessons` | `decimal(12,1)` | NO | `0.0` | 期末余额合计 |
| `generated_time` | `datetime` | YES | `NULL` | 生成时间 |
| `confirmed_by` | `bigint` | YES | `NULL` | 确认人 |
| `confirmed_time` | `datetime` | YES | `NULL` | 确认时间 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_period` (`tenant_id`, `period`)`

## TBL-18 `edu_reconcile_snapshot`（课时对账快照）

- PRD 字段清单：`requirements/04-field-spec.md` §14
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：19；索引数：4

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `period` | `char(7)` | NO | — | 月份 yyyy-MM |
| `student_id` | `bigint` | NO | — | 学员编号 |
| `course_id` | `bigint` | NO | — | 课程编号 |
| `student_course_id` | `bigint` | NO | — | 课时账户编号 |
| `begin_lessons` | `decimal(8,1)` | NO | `0.0` | 期初课时 |
| `end_lessons` | `decimal(8,1)` | NO | `0.0` | 期末课时 |
| `purchased` | `decimal(8,1)` | NO | `0.0` | 当月购买 |
| `gifted` | `decimal(8,1)` | NO | `0.0` | 当月赠送 |
| `consumed` | `decimal(8,1)` | NO | `0.0` | 当月消耗 |
| `refunded` | `decimal(8,1)` | NO | `0.0` | 当月退费 |
| `expired` | `decimal(8,1)` | NO | `0.0` | 当月过期 |
| `diff_lessons` | `decimal(8,1)` | NO | `0.0` | 差额 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_period_account` (`tenant_id`, `period`, `student_course_id`)`
- `KEY `idx_tenant_period` (`tenant_id`, `period`)`
- `KEY `idx_tenant_student` (`tenant_id`, `student_id`)`

## TBL-19 `edu_tenant_config`（租户配置）

- PRD 字段清单：`requirements/04-field-spec.md` §15
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：10；索引数：2

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `config_key` | `varchar(100)` | NO | — | 配置键 |
| `value` | `varchar(500)` | NO | — | 配置值 |
| `remark` | `varchar(500)` | YES | `NULL` | 说明 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_key` (`tenant_id`, `config_key`)`

## TBL-20 `edu_import_log`（导入日志）

- PRD 字段清单：`requirements/04-field-spec.md` §16
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：16；索引数：2

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `biz_type` | `varchar(50)` | NO | — | 业务类型：student/order/account |
| `file_name` | `varchar(255)` | YES | `NULL` | 文件名 |
| `file_url` | `varchar(512)` | YES | `NULL` | 文件地址 |
| `total_rows` | `int` | NO | `0` | 总行数 |
| `success_rows` | `int` | NO | `0` | 成功行数 |
| `fail_rows` | `int` | NO | `0` | 失败行数 |
| `fail_detail` | `text` | YES | `NULL` | 失败明细 JSON |
| `status` | `tinyint` | NO | `0` | 状态：0处理中 1成功 2部分失败 3失败 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `KEY `idx_tenant_biz_time` (`tenant_id`, `biz_type`, `create_time`)`

## TBL-21 `edu_dict_type`（字典类型（租户级））

- PRD 字段清单：`requirements/04-field-spec.md` §17
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：11；索引数：2

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `name` | `varchar(100)` | NO | — | 字典名称 |
| `type` | `varchar(100)` | NO | — | 字典类型 |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_type` (`tenant_id`, `type`)`

## TBL-22 `edu_dict_data`（字典数据（租户级））

- PRD 字段清单：`requirements/04-field-spec.md` §17
- 多租户字段：`tenant_id`（NOT NULL，参与全部唯一索引前缀）；校区字段：无
- 字段数：15；索引数：3

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | AUTO_INCREMENT | 编号 |
| `sort` | `int` | NO | `0` | 排序 |
| `label` | `varchar(100)` | NO | — | 字典标签 |
| `value` | `varchar(100)` | NO | — | 字典键值 |
| `dict_type` | `varchar(100)` | NO | — | 字典类型 |
| `status` | `tinyint` | NO | `0` | 状态：0启用 1停用 |
| `color_type` | `varchar(100)` | YES | `''` | 颜色类型 |
| `css_class` | `varchar(100)` | YES | `''` | CSS 样式 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `creator` | `varchar(64)` | YES | `''` | 创建者 |
| `create_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 创建时间 |
| `updater` | `varchar(64)` | YES | `''` | 更新者 |
| `update_time` | `datetime` | NO | `CURRENT_TIMESTAMP` | 更新时间 |
| `deleted` | `bit(1)` | NO | `b'0'` | 是否删除 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

索引：

- `PRIMARY KEY (`id`)`
- `UNIQUE KEY `uk_tenant_type_value` (`tenant_id`, `dict_type`, `value`)`
- `KEY `idx_tenant_type` (`tenant_id`, `dict_type`)`

## 附：与 PRD 字段清单的对照

| 表编号 | 表名 | PRD 章节 |
|---|---|---|
| TBL-01 | `edu_student` | `requirements/04-field-spec.md` §1 |
| TBL-02 | `edu_student_guardian` | `requirements/04-field-spec.md` §2 |
| TBL-03 | `edu_follow_up` | `requirements/04-field-spec.md` §3 |
| TBL-04 | `edu_trial` | `requirements/04-field-spec.md` §4 |
| TBL-05 | `edu_teacher` | `requirements/04-field-spec.md` §5 |
| TBL-06 | `edu_course` | `requirements/04-field-spec.md` §6 |
| TBL-07 | `edu_class` | `requirements/04-field-spec.md` §7 |
| TBL-08 | `edu_class_student` | `requirements/04-field-spec.md` §7 |
| TBL-09 | `edu_lesson` | `requirements/04-field-spec.md` §8 |
| TBL-10 | `edu_attendance` | `requirements/04-field-spec.md` §9 |
| TBL-11 | `edu_student_course` | `requirements/04-field-spec.md` §10 |
| TBL-12 | `edu_lesson_consume` | `requirements/04-field-spec.md` §11 |
| TBL-13 | `edu_order` | `requirements/04-field-spec.md` §12 |
| TBL-14 | `edu_order_item` | `requirements/04-field-spec.md` §12 |
| TBL-15 | `edu_payment` | `requirements/04-field-spec.md` §13 |
| TBL-16 | `edu_refund` | `requirements/04-field-spec.md` §13 |
| TBL-17 | `edu_reconcile_batch` | `requirements/04-field-spec.md` §14 |
| TBL-18 | `edu_reconcile_snapshot` | `requirements/04-field-spec.md` §14 |
| TBL-19 | `edu_tenant_config` | `requirements/04-field-spec.md` §15 |
| TBL-20 | `edu_import_log` | `requirements/04-field-spec.md` §16 |
| TBL-21 | `edu_dict_type` | `requirements/04-field-spec.md` §17 |
| TBL-22 | `edu_dict_data` | `requirements/04-field-spec.md` §17 |
