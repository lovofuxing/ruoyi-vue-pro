-- 05 排课与课次 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-09 edu_lesson
CREATE TABLE IF NOT EXISTS `edu_lesson` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id` bigint NOT NULL COMMENT '班级编号',
  `course_id` bigint NOT NULL COMMENT '课程编号（冗余）',
  `teacher_id` bigint NULL DEFAULT NULL COMMENT '授课老师',
  `classroom` varchar(50) NULL DEFAULT NULL COMMENT '教室',
  `lesson_date` date NOT NULL COMMENT '上课日期',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `seq_no` int NULL DEFAULT NULL COMMENT '第几次课',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0待上课 1已上课 2已取消 3已调课',
  `source` tinyint NOT NULL DEFAULT 1 COMMENT '来源：1手工 2批量 3调课',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_class_date` (`tenant_id`, `class_id`, `lesson_date`),
  KEY `idx_tenant_teacher_date` (`tenant_id`, `teacher_id`, `lesson_date`),
  KEY `idx_tenant_date_status` (`tenant_id`, `lesson_date`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课次';
