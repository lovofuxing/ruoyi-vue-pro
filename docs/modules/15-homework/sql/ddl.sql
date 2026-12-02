-- 15 课后作业 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-30 edu_homework
CREATE TABLE IF NOT EXISTS `edu_homework` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id` bigint NOT NULL COMMENT '班级编号',
  `lesson_id` bigint NULL DEFAULT NULL COMMENT '关联课次；为空 = 不绑定课次',
  `title` varchar(100) NOT NULL COMMENT '标题',
  `content` varchar(2000) NULL DEFAULT '' COMMENT '作业内容',
  `attach_urls` varchar(1000) NULL DEFAULT '' COMMENT '附件 URL，英文逗号分隔，最多 5 个',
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
  KEY `idx_tenant_class_publish` (`tenant_id`, `class_id`, `publish_time`),
  KEY `idx_tenant_lesson` (`tenant_id`, `lesson_id`),
  KEY `idx_tenant_status_due` (`tenant_id`, `status`, `due_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课后作业';

-- TBL-31 edu_homework_record
CREATE TABLE IF NOT EXISTS `edu_homework_record` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `homework_id` bigint NOT NULL COMMENT '作业编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0未交 1已交 2已批改',
  `score` decimal(5,1) NULL DEFAULT NULL COMMENT '得分 0-100，已批改必填',
  `remark` varchar(200) NULL DEFAULT NULL COMMENT '评语',
  `finish_time` datetime NULL DEFAULT NULL COMMENT '完成时间',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_homework_student` (`tenant_id`, `homework_id`, `student_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='作业提交记录';