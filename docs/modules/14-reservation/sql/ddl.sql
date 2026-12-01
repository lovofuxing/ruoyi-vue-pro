-- 14 班级约课 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-27 edu_reservation
CREATE TABLE IF NOT EXISTS `edu_reservation` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `biz_type` tinyint NOT NULL DEFAULT 1 COMMENT '约课类型：1 班级约课 2 私教约课（D-34）',
  `target_id` bigint NOT NULL DEFAULT 0 COMMENT '约课目标：biz_type=1 指向课次 edu_lesson.id，biz_type=2 指向可约时段 edu_teacher_available.id（D-35）',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `course_id` bigint NOT NULL DEFAULT 0 COMMENT '课程编号：班级约课取该班课程，私教约课取学员所购课程',
  `teacher_id` bigint NOT NULL DEFAULT 0 COMMENT '老师编号：私教约课必填，班级约课取课次老师',
  `reserve_date` date NOT NULL COMMENT '约课日期',
  `start_time` time NOT NULL COMMENT '开始时间',
  `end_time` time NOT NULL COMMENT '结束时间',
  `channel` tinyint NOT NULL DEFAULT 1 COMMENT '来源渠道：1机构代约 2家长自助 3小程序 4开放接口（首发只产生 1，D-33）',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0待确认 1已确认 2已取消 3已上课 4爽约 5待审核（仅 reservation.auto-join-lesson=false）',
  `lesson_id` bigint NOT NULL DEFAULT 0 COMMENT '成课后生成的课次：私教约课达最低人数时生成；班级约课等于 target_id',
  `approve_time` datetime NULL DEFAULT NULL COMMENT '审核通过时间；未开启审核为空',
  `cancel_time` datetime NULL DEFAULT NULL COMMENT '取消时间',
  `operator_id` bigint NOT NULL DEFAULT 0 COMMENT '操作人编号（员工/家长/学员，随 operator_type）',
  `operator_type` tinyint NOT NULL DEFAULT 1 COMMENT '操作者身份：1员工 2家长 3学员本人（首发只产生 1，D-33）',
  `remark` varchar(200) NULL DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_biz_target_student` (`tenant_id`, `biz_type`, `target_id`, `student_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`, `reserve_date`),
  KEY `idx_tenant_biz_date` (`tenant_id`, `biz_type`, `reserve_date`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='约课记录';
