-- 15 课后作业 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 建 TBL-30 作业主表、TBL-31 作业-学员记录表（D-49）与 TBL-32 作业布置对象表（D-52）。
-- 学员/家长在线提交仍不做（OP-13）；记录行由老师在发布后批量登记与批改。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-30 edu_homework
CREATE TABLE IF NOT EXISTS `edu_homework` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `lesson_id` bigint NULL DEFAULT NULL COMMENT '关联课次；为空 = 不绑定课次；填了必须属于某个班级目标',
  `title` varchar(100) NOT NULL COMMENT '标题',
  `content` varchar(2000) NULL DEFAULT '' COMMENT '作业内容',
  `attach_urls` varchar(1100) NULL DEFAULT '' COMMENT '附件 URL，英文逗号分隔，最多 5 个，每个 ≤200 字符（最坏 1004）',
  `publish_time` datetime NULL DEFAULT NULL COMMENT '发布时间；草稿为空',
  `due_time` datetime NOT NULL COMMENT '截止时间',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0草稿 1已发布 2已截止',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_lesson` (`tenant_id`, `lesson_id`),
  KEY `idx_tenant_status_due` (`tenant_id`, `status`, `due_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课后作业';

-- TBL-31 edu_homework_record
CREATE TABLE IF NOT EXISTS `edu_homework_record` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `homework_id` bigint NOT NULL COMMENT '作业编号 edu_homework.id',
  `student_id` bigint NOT NULL COMMENT '学员编号 edu_student.id',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0未交 1已交 2已批改',
  `submit_time` datetime NULL DEFAULT NULL COMMENT '老师标记已交的时间；未交为空',
  `score` decimal(5,1) NULL DEFAULT NULL COMMENT '批改得分 0.0-100.0；仅已批改有值',
  `remark` varchar(255) NULL DEFAULT '' COMMENT '批改评语',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_homework_student` (`tenant_id`, `homework_id`, `student_id`, `deleted`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课后作业学员记录';

-- TBL-32 edu_homework_target
CREATE TABLE IF NOT EXISTS `edu_homework_target` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `homework_id` bigint NOT NULL COMMENT '作业编号 edu_homework.id',
  `target_type` tinyint NOT NULL COMMENT '对象类型：1 班级 2 学员',
  `target_id` bigint NOT NULL COMMENT '对象编号：target_type=1 指向 edu_class.id，=2 指向 edu_student.id',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_homework_target` (`tenant_id`, `homework_id`, `target_type`, `target_id`, `deleted`),
  KEY `idx_tenant_target` (`tenant_id`, `target_type`, `target_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='作业布置对象';
