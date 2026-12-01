-- 06 点名与考勤 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-12 edu_lesson_student
CREATE TABLE IF NOT EXISTS `edu_lesson_student` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `lesson_id` bigint NOT NULL COMMENT '课次编号',
  `class_id` bigint NULL DEFAULT NULL COMMENT '班级编号；为空 = 补课/调课生',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `consume_course_id` bigint NOT NULL DEFAULT 0 COMMENT '实际消费课程：扣课账户由此决定',
  `consume_teacher_id` bigint NOT NULL DEFAULT 0 COMMENT '实际消费老师：私教账户维度，班课为 0',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0未点名 1出勤 2缺勤 3请假 4补课',
  `join_reason` tinyint NOT NULL DEFAULT 1 COMMENT '加入原因：1班级名单 2约课 3补课 4调课（D-35）',
  `dec_lessons` decimal(4,1) NOT NULL DEFAULT 0.0 COMMENT '实扣课时数',
  `deducted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否已扣课',
  `check_time` datetime NULL DEFAULT NULL COMMENT '点名时间',
  `operator_id` bigint NULL DEFAULT NULL COMMENT '操作人',
  `score` tinyint NULL DEFAULT NULL COMMENT '课堂评分 1-5',
  `evaluation` varchar(200) NULL DEFAULT NULL COMMENT '课堂评价',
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课次学员';

-- TBL-13 edu_lesson_teacher
CREATE TABLE IF NOT EXISTS `edu_lesson_teacher` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `lesson_id` bigint NOT NULL COMMENT '课次编号',
  `teacher_id` bigint NOT NULL COMMENT '老师编号',
  `type` tinyint NOT NULL DEFAULT 1 COMMENT '类型：1主讲 2助教',
  `commission` decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT '本次课时费',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_lesson_teacher` (`tenant_id`, `lesson_id`, `teacher_id`),
  KEY `idx_tenant_teacher` (`tenant_id`, `teacher_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课次老师';
