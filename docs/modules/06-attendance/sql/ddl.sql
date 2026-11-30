-- 06 点名与考勤 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-10 edu_attendance
CREATE TABLE IF NOT EXISTS `edu_attendance` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `lesson_id` bigint NOT NULL COMMENT '课次编号',
  `class_id` bigint NOT NULL COMMENT '班级编号（冗余）',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0未点名 1出勤 2缺勤 3请假 4补课',
  `check_time` datetime NULL DEFAULT NULL COMMENT '点名时间',
  `operator_id` bigint NULL DEFAULT NULL COMMENT '操作人',
  `source` tinyint NOT NULL DEFAULT 1 COMMENT '来源：1老师 2前台 3导入',
  `consume_status` tinyint NOT NULL DEFAULT 0 COMMENT '课消状态：0未扣 1已扣 2已撤销',
  `remark` varchar(200) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_lesson_student` (`tenant_id`, `lesson_id`, `student_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`),
  KEY `idx_tenant_class` (`tenant_id`, `class_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='点名记录';
