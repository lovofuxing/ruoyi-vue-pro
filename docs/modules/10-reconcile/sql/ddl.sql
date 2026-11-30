-- 10 课时对账 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-20 edu_reconcile_batch
CREATE TABLE IF NOT EXISTS `edu_reconcile_batch` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `period` char(7) NOT NULL COMMENT '月份 yyyy-MM',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0已生成 1已确认 2已锁定',
  `account_count` int NOT NULL DEFAULT 0 COMMENT '账户数',
  `diff_count` int NOT NULL DEFAULT 0 COMMENT '差异账户数',
  `balance_lessons` decimal(12,1) NOT NULL DEFAULT 0.0 COMMENT '期末余额合计',
  `generated_time` datetime NULL DEFAULT NULL COMMENT '生成时间',
  `confirmed_by` bigint NULL DEFAULT NULL COMMENT '确认人',
  `confirmed_time` datetime NULL DEFAULT NULL COMMENT '确认时间',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_period` (`tenant_id`, `period`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='对账批次';

-- TBL-21 edu_reconcile_snapshot
CREATE TABLE IF NOT EXISTS `edu_reconcile_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `period` char(7) NOT NULL COMMENT '月份 yyyy-MM',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `course_id` bigint NOT NULL COMMENT '课程编号',
  `student_course_id` bigint NOT NULL COMMENT '课时账户编号',
  `begin_lessons` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '期初课时',
  `end_lessons` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '期末课时',
  `purchased` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '当月购买',
  `gifted` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '当月赠送',
  `consumed` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '当月消耗',
  `refunded` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '当月退费',
  `expired` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '当月过期',
  `diff_lessons` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '差额',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_period_account` (`tenant_id`, `period`, `student_course_id`),
  KEY `idx_tenant_period` (`tenant_id`, `period`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='对账快照';
