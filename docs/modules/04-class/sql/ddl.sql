-- 04 班级与分班 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-07 edu_class
CREATE TABLE IF NOT EXISTS `edu_class` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `course_id` bigint NOT NULL COMMENT '主课程编号；仅列表默认展示与排课默认值，多课程见 edu_class_course（D-30）',
  `name` varchar(100) NOT NULL COMMENT '班级名称',
  `teacher_id` bigint NULL DEFAULT NULL COMMENT '班主任/授课老师',
  `classroom` varchar(50) NULL DEFAULT NULL COMMENT '教室',
  `capacity` int NOT NULL DEFAULT 20 COMMENT '容量',
  `deduct_lessons` decimal(4,1) NOT NULL DEFAULT 0.0 COMMENT '每次扣减课时；0 = 取课程 dec_lessons',
  `teach_lessons` decimal(4,1) NOT NULL DEFAULT 0.0 COMMENT '每次授课课时（课酬结算口径）；0 = 取课程',
  `lesson_minutes` int NOT NULL DEFAULT 0 COMMENT '单次上课时长（分钟）；0 = 取课程',
  `min_open_students` int NOT NULL DEFAULT 0 COMMENT '开课人数下限；0 = 不限制',
  `leave_deduct_mode` tinyint NOT NULL DEFAULT 0 COMMENT '请假扣课时：0 不扣 1 扣 2 部分免扣（免扣比例取课程）',
  `absent_deduct` bit(1) NOT NULL DEFAULT b'1' COMMENT '未到是否扣课时：1 扣 0 不扣',
  `allow_online_select` bit(1) NOT NULL DEFAULT b'0' COMMENT '该班是否允许被约/被选：1 允许 0 不允许（后台代选与将来家长端同一判定，D-33）',
  `capacity_overflow` tinyint NOT NULL DEFAULT 0 COMMENT '超额限制：0 不可超额 1 可超额（超额比例取课程）',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0招生中 1开课中 2已结课 3已取消',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_course` (`tenant_id`, `course_id`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='班级';

-- TBL-08 edu_class_student
CREATE TABLE IF NOT EXISTS `edu_class_student` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id` bigint NOT NULL COMMENT '班级编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `consume_course_id` bigint NOT NULL DEFAULT 0 COMMENT '默认消费课程：点名按此课程扣课',
  `reason` tinyint NOT NULL DEFAULT 1 COMMENT '入班原因：1报名 2补课 3试听 4转班',
  `join_date` date NOT NULL COMMENT '入班日期',
  `quit_date` date NULL DEFAULT NULL COMMENT '退班/转班日期',
  `status` tinyint NOT NULL DEFAULT 1 COMMENT '状态：1在读 2已转班 3已退班',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_class_student` (`tenant_id`, `class_id`, `student_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='班级学员';

-- TBL-26 edu_class_course
CREATE TABLE IF NOT EXISTS `edu_class_course` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id` bigint NOT NULL COMMENT '班级编号',
  `course_id` bigint NOT NULL COMMENT '课程编号',
  `dec_lessons` decimal(4,1) NOT NULL DEFAULT 0.0 COMMENT '该班该课程的每次扣课数；0 = 取课程 dec_lessons',
  `is_primary` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否主课程：仅用于列表默认展示，不影响扣课',
  `sort` int NOT NULL DEFAULT 0 COMMENT '排序',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_class_course` (`tenant_id`, `class_id`, `course_id`),
  KEY `idx_tenant_course` (`tenant_id`, `course_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='班级关联课程';
