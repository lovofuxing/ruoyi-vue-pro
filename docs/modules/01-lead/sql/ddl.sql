-- 01 销售线索 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-01 edu_follow_up
CREATE TABLE IF NOT EXISTS `edu_follow_up` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `type` varchar(20) NOT NULL COMMENT '跟进方式（字典 edu_follow_type）',
  `stage` varchar(20) NULL DEFAULT NULL COMMENT '跟进阶段（字典 edu_follow_stage）',
  `content` varchar(1000) NULL DEFAULT NULL COMMENT '沟通内容',
  `planned_time` datetime NULL DEFAULT NULL COMMENT '计划下次跟进时间',
  `finish_time` datetime NULL DEFAULT NULL COMMENT '完成时间',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0待跟进 1已完成 2已取消',
  `track_user_id` bigint NULL DEFAULT NULL COMMENT '跟进人',
  `course_id` bigint NULL DEFAULT NULL COMMENT '关联课程',
  `next_remark` varchar(500) NULL DEFAULT NULL COMMENT '下次跟进备注',
  `images` varchar(2000) NULL DEFAULT NULL COMMENT '图片 JSON 数组',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_student_time` (`tenant_id`, `student_id`, `create_time`),
  KEY `idx_tenant_status_plan` (`tenant_id`, `status`, `planned_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='跟进记录';

-- TBL-02 edu_trial
CREATE TABLE IF NOT EXISTS `edu_trial` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `course_id` bigint NOT NULL COMMENT '试听课程',
  `class_id` bigint NULL DEFAULT NULL COMMENT '试听班级',
  `lesson_id` bigint NULL DEFAULT NULL COMMENT '关联课次',
  `trial_date` date NOT NULL COMMENT '试听日期',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `teacher_id` bigint NULL DEFAULT NULL COMMENT '试听老师',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0已预约 1已体验 2已过期 3已取消',
  `converted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否转化报名',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`),
  KEY `idx_tenant_date` (`tenant_id`, `trial_date`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='试听记录';
