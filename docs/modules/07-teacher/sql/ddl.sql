-- 07 老师 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-14 edu_teacher
CREATE TABLE IF NOT EXISTS `edu_teacher` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '关联系统用户，非空且租户内唯一（身份信息读 system_users）',
  `entry_date` date NULL DEFAULT NULL COMMENT '入职日期',
  `teacher_level` tinyint NOT NULL DEFAULT 1 COMMENT '教师级别：1初级 2中级 3高级',
  `teach_course_ids` varchar(500) NULL DEFAULT NULL COMMENT '可授课程 id，逗号分隔',
  `fee_standard` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '课时费标准',
  `settle_method` tinyint NOT NULL DEFAULT 1 COMMENT '结算方式：1按课时 2按月',
  `subject` varchar(100) NULL DEFAULT NULL COMMENT '科目（字典 edu_subject，多选逗号分隔）',
  `intro` varchar(500) NULL DEFAULT NULL COMMENT '简介',
  `sort` int NOT NULL DEFAULT 0 COMMENT '排序',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_user` (`tenant_id`, `user_id`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='老师';
