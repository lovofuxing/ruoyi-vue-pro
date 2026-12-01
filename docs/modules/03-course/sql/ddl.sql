-- 03 课程与收费 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-05 edu_course
CREATE TABLE IF NOT EXISTS `edu_course` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(100) NOT NULL COMMENT '课程名称',
  `code` varchar(50) NULL DEFAULT NULL COMMENT '课程编码，租户内唯一',
  `class_type` tinyint NOT NULL DEFAULT 2 COMMENT '班型：1一对一 2班课',
  `deduct_mode` tinyint NOT NULL DEFAULT 1 COMMENT '扣课方式：1按课时 2按天',
  `total_lessons` decimal(6,1) NOT NULL DEFAULT 0.0 COMMENT '标准总课时（历史字段，扣课以课次 dec_count 为准）',
  `lesson_minutes` int NOT NULL DEFAULT 45 COMMENT '单次课时长（分钟）',
  `unit_price` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '课时单价',
  `valid_days` int NOT NULL DEFAULT 0 COMMENT '有效期天数，0=永久',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `sort` int NOT NULL DEFAULT 0 COMMENT '排序',
  `description` varchar(500) NULL DEFAULT NULL COMMENT '课程说明',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `max_students` int NOT NULL DEFAULT 0 COMMENT '人数上限：私教 1/2/3；0 = 按班级容量',
  `dec_lessons` decimal(4,1) NOT NULL DEFAULT 1.0 COMMENT '默认每次扣课时数',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_code` (`tenant_id`, `code`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课程';

-- TBL-06 edu_course_price
CREATE TABLE IF NOT EXISTS `edu_course_price` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `course_id` bigint NOT NULL COMMENT '课程编号',
  `name` varchar(100) NOT NULL COMMENT '价目名称，同课程内唯一',
  `price_type` tinyint NOT NULL DEFAULT 1 COMMENT '价格类型：1课时包 2周期班 3一对一',
  `total_lessons` decimal(6,1) NOT NULL DEFAULT 0.0 COMMENT '总课时（课时包/一对一）',
  `gift_lessons` decimal(6,1) NOT NULL DEFAULT 0.0 COMMENT '赠送课时',
  `price` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '标准售价',
  `valid_days` int NOT NULL DEFAULT 0 COMMENT '有效期天数，0=永久',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `sort` int NOT NULL DEFAULT 0 COMMENT '排序',
  `description` varchar(500) NULL DEFAULT NULL COMMENT '说明',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_course_name` (`tenant_id`, `course_id`, `name`),
  KEY `idx_tenant_course` (`tenant_id`, `course_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='课程标准收费';
