-- 14 约课 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-27 edu_reservation_plan
CREATE TABLE IF NOT EXISTS `edu_reservation_plan` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(100) NOT NULL COMMENT '计划名称',
  `course_id` bigint NOT NULL COMMENT '课程编号',
  `teacher_id` bigint NOT NULL DEFAULT 0 COMMENT '老师编号，0 = 不限',
  `classroom` varchar(50) NULL DEFAULT NULL COMMENT '教室',
  `week_day` tinyint NOT NULL DEFAULT 1 COMMENT '星期：1-7',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `start_date` date NOT NULL COMMENT '生效开始日期',
  `end_date` date NOT NULL COMMENT '生效结束日期',
  `capacity` int NOT NULL DEFAULT 1 COMMENT '可约人数',
  `max_per_student` int NOT NULL DEFAULT 1 COMMENT '每名学员可约次数上限',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0草稿 1已发布 2已关闭',
  `publish_time` datetime NULL DEFAULT NULL COMMENT '发布时间',
  `close_time` datetime NULL DEFAULT NULL COMMENT '关闭时间',
  `remark` varchar(200) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_teacher_time` (`tenant_id`, `teacher_id`, `week_day`, `start_time`),
  KEY `idx_tenant_course` (`tenant_id`, `course_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='约课计划';

-- TBL-28 edu_reservation
CREATE TABLE IF NOT EXISTS `edu_reservation` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `plan_id` bigint NOT NULL COMMENT '约课计划编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `course_id` bigint NOT NULL COMMENT '课程编号（冗余）',
  `teacher_id` bigint NOT NULL DEFAULT 0 COMMENT '老师编号（冗余）',
  `reserve_date` date NOT NULL COMMENT '约课日期',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `channel` tinyint NOT NULL DEFAULT 1 COMMENT '来源渠道：1机构代约 2家长自助 3小程序 4开放接口（首发只产生 1，D-33）',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0待确认 1已确认 2已取消 3已上课 4爽约',
  `lesson_id` bigint NOT NULL DEFAULT 0 COMMENT '关联课次，0 = 未生成',
  `cancel_time` datetime NULL DEFAULT NULL COMMENT '取消时间',
  `operator_id` bigint NOT NULL DEFAULT 0 COMMENT '操作人编号（员工/家长/学员，随 operator_type）',
  `operator_type` tinyint NOT NULL DEFAULT 1 COMMENT '操作者身份：1员工 2家长 3学员本人（首发只产生 1，D-33）',
  `remark` varchar(200) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_plan_student_date` (`tenant_id`, `plan_id`, `student_id`, `reserve_date`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`, `reserve_date`),
  KEY `idx_tenant_plan_date` (`tenant_id`, `plan_id`, `reserve_date`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='约课记录';

-- TBL-29 edu_teacher_available
CREATE TABLE IF NOT EXISTS `edu_teacher_available` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `teacher_id` bigint NOT NULL COMMENT '老师编号',
  `week_day` tinyint NOT NULL DEFAULT 1 COMMENT '星期：1-7',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_teacher_slot` (`tenant_id`, `teacher_id`, `week_day`, `start_time`),
  KEY `idx_tenant_teacher` (`tenant_id`, `teacher_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='老师可约时间';
