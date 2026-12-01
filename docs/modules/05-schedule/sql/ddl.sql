-- 05 排课与课次 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-09 edu_lesson
CREATE TABLE IF NOT EXISTS `edu_lesson` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id` bigint NULL DEFAULT NULL COMMENT '班级编号；为空 = 私教课或临时课',
  `schedule_id` bigint NULL DEFAULT NULL COMMENT '排课计划编号；手工排课为空',
  `course_id` bigint NOT NULL COMMENT '课程编号（冗余）',
  `dec_count` decimal(4,1) NOT NULL DEFAULT 1.0 COMMENT '本次应扣课时数',
  `on_trial` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否试听课次',
  `teacher_id` bigint NULL DEFAULT NULL COMMENT '授课老师',
  `classroom` varchar(50) NULL DEFAULT NULL COMMENT '教室',
  `lesson_date` date NOT NULL COMMENT '上课日期',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `seq_no` int NULL DEFAULT NULL COMMENT '第几次课',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0待上课 1已上课 2已取消 3已停课',
  `source` tinyint NOT NULL DEFAULT 1 COMMENT '来源：1手工 2批量 3调课',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `open_reserve` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否开放约课：1 开放（D-35）',
  `reserve_capacity` int NOT NULL DEFAULT 0 COMMENT '本课次可约人数上限；0 = 取班级容量',
  `max_per_student` int NOT NULL DEFAULT 1 COMMENT '每名学员本课次可约次数上限',
  `min_students` int NOT NULL DEFAULT 0 COMMENT '最低开课人数：0 = 取班级 min_open_students，1-500 覆盖（D-36）',
  `conflict_flag` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否带冲突保存：1 是（D-32）',
  `conflict_detail` varchar(1000) NULL DEFAULT NULL COMMENT '冲突明细快照（老师/教室/学员）',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_class_date` (`tenant_id`, `class_id`, `lesson_date`),
  KEY `idx_tenant_teacher_date` (`tenant_id`, `teacher_id`, `lesson_date`),
  KEY `idx_tenant_date_status` (`tenant_id`, `lesson_date`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课次';

-- TBL-10 edu_schedule_plan
CREATE TABLE IF NOT EXISTS `edu_schedule_plan` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id` bigint NOT NULL DEFAULT 0 COMMENT '班级编号，0 = 私教/无班计划',
  `course_id` bigint NOT NULL COMMENT '课程编号',
  `name` varchar(100) NOT NULL COMMENT '计划名称',
  `start_date` date NOT NULL COMMENT '计划开始日期',
  `end_date` date NOT NULL COMMENT '计划结束日期',
  `dec_lessons` decimal(4,1) NOT NULL DEFAULT 1.0 COMMENT '每次扣课时数（默认值，可逐课次调整）',
  `lesson_count` int NOT NULL DEFAULT 0 COMMENT '预排课次数量',
  `exclude_holiday` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否排除节假日',
  `conflict_result` varchar(1000) NULL DEFAULT NULL COMMENT '生成时冲突检查结果摘要',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0草稿 1已生成 2已停用',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_class` (`tenant_id`, `class_id`, `status`),
  KEY `idx_tenant_course` (`tenant_id`, `course_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='排课计划';

-- TBL-11 edu_schedule_rule
CREATE TABLE IF NOT EXISTS `edu_schedule_rule` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `plan_id` bigint NOT NULL COMMENT '排课计划编号',
  `week_day` tinyint NOT NULL DEFAULT 1 COMMENT '星期几：1 周一 … 7 周日',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `classroom` varchar(50) NULL DEFAULT NULL COMMENT '教室',
  `teacher_id` bigint NULL DEFAULT NULL COMMENT '授课老师',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_plan` (`tenant_id`, `plan_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='排课时段规则';
