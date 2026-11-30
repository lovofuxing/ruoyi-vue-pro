-- 02 学员 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-03 edu_student
CREATE TABLE IF NOT EXISTS `edu_student` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_no` varchar(32) NOT NULL COMMENT '学员编号，租户内唯一',
  `name` varchar(50) NOT NULL COMMENT '姓名',
  `gender` tinyint NOT NULL DEFAULT 0 COMMENT '性别：0未知 1男 2女',
  `birthday` date NULL DEFAULT NULL COMMENT '生日',
  `mobile` varchar(20) NULL DEFAULT NULL COMMENT '手机号',
  `avatar` varchar(512) NULL DEFAULT NULL COMMENT '头像',
  `school` varchar(100) NULL DEFAULT NULL COMMENT '就读学校',
  `grade` varchar(50) NULL DEFAULT NULL COMMENT '就读年级（字典 edu_grade）',
  `address` varchar(200) NULL DEFAULT NULL COMMENT '家庭住址',
  `id_card` varchar(32) NULL DEFAULT NULL COMMENT '身份证号',
  `source` varchar(50) NULL DEFAULT NULL COMMENT '来源（字典 edu_student_source）',
  `intention_level` varchar(20) NULL DEFAULT NULL COMMENT '意向级别（字典 edu_intention_level）',
  `status` tinyint NOT NULL DEFAULT 1 COMMENT '状态：1潜在 2已报名 3已结课 4已退费 5已流失',
  `track_user_id` bigint NULL DEFAULT NULL COMMENT '跟进人（system_users.id）',
  `learning_manager_id` bigint NULL DEFAULT NULL COMMENT '学管师（system_users.id）',
  `first_track_time` datetime NULL DEFAULT NULL COMMENT '首次跟进时间',
  `last_track_time` datetime NULL DEFAULT NULL COMMENT '最近跟进时间',
  `next_track_time` datetime NULL DEFAULT NULL COMMENT '下次跟进时间',
  `enroll_time` datetime NULL DEFAULT NULL COMMENT '首次报名时间',
  `tags` varchar(200) NULL DEFAULT NULL COMMENT '标签，逗号分隔',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '备注',
  `points` int NOT NULL DEFAULT 0 COMMENT '积分（P1 启用）',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_student_no` (`tenant_id`, `student_no`),
  KEY `idx_tenant_mobile` (`tenant_id`, `mobile`),
  KEY `idx_tenant_status_track` (`tenant_id`, `status`, `track_user_id`),
  KEY `idx_tenant_next_track` (`tenant_id`, `next_track_time`),
  KEY `idx_tenant_create_time` (`tenant_id`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='学员（线索同表，D-01）';

-- TBL-04 edu_student_guardian
CREATE TABLE IF NOT EXISTS `edu_student_guardian` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `name` varchar(50) NOT NULL COMMENT '监护人姓名',
  `relation` varchar(20) NOT NULL COMMENT '关系（字典 edu_guardian_relation）',
  `mobile` varchar(20) NOT NULL COMMENT '手机号',
  `is_primary` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否主联系人',
  `remark` varchar(200) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='学员监护人';

-- TBL-19 edu_student_no_seq
CREATE TABLE IF NOT EXISTS `edu_student_no_seq` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `year` int NOT NULL COMMENT '入学年份',
  `current_no` int NOT NULL DEFAULT 0 COMMENT '当年已用最大序号',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_year` (`tenant_id`, `year`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='学员编号序列';
