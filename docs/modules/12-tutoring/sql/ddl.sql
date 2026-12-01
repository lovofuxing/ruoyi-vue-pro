-- 12 私教约课 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-29 edu_teacher_available
CREATE TABLE IF NOT EXISTS `edu_teacher_available` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `teacher_id` bigint NOT NULL COMMENT '老师编号',
  `week_day` tinyint NOT NULL DEFAULT 1 COMMENT '星期：1-7',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `max_students` tinyint NOT NULL DEFAULT 1 COMMENT '该时段上座上限：1-3（1v1/1v2/1v3，D-34）',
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
