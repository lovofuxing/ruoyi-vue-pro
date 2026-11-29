-- =============================================================
-- 教育模块建表脚本 V1
-- 目标库：MySQL 8.0，库名同 ruoyi-vue-pro
-- 可重复执行：全部 CREATE TABLE IF NOT EXISTS + 索引内联
-- 说明：
--   1) 所有表均带 tenant_id，对应 DO 必须 extends TenantBaseDO
--   2) 唯一索引一律以 tenant_id 开头（租户内唯一，跨租户可重复）
--   3) 不建物理外键，引用字段只存 bigint
--   4) 金额 decimal(12,2)，课时 decimal(8,1)
--   5) 本脚本尚未在任何数据库执行
-- =============================================================

SET NAMES utf8mb4;

-- -------------------------------------------------------------
-- 1. 学员 / 线索
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_student` (
  `id`                 bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_no`         varchar(32)  NOT NULL COMMENT '学员编号，租户内唯一',
  `name`               varchar(50)  NOT NULL COMMENT '姓名',
  `gender`             tinyint      NOT NULL DEFAULT 0 COMMENT '性别：0未知 1男 2女',
  `birthday`           date                  DEFAULT NULL COMMENT '生日',
  `mobile`             varchar(20)           DEFAULT NULL COMMENT '手机号',
  `avatar`             varchar(512)          DEFAULT NULL COMMENT '头像',
  `school`             varchar(100)          DEFAULT NULL COMMENT '就读学校',
  `grade`              varchar(50)           DEFAULT NULL COMMENT '就读年级（字典 edu_grade）',
  `address`            varchar(200)          DEFAULT NULL COMMENT '家庭住址',
  `id_card`            varchar(32)           DEFAULT NULL COMMENT '身份证号',
  `source`             varchar(50)           DEFAULT NULL COMMENT '来源（字典 edu_student_source）',
  `intention_level`    varchar(20)           DEFAULT NULL COMMENT '意向级别（字典 edu_intention_level）',
  `status`             tinyint      NOT NULL DEFAULT 1 COMMENT '状态：1潜在 2已报名 3已结课 4已退费 5已流失',
  `track_user_id`      bigint                DEFAULT NULL COMMENT '跟进人（system_users.id）',
  `learning_manager_id` bigint               DEFAULT NULL COMMENT '学管师（system_users.id）',
  `first_track_time`   datetime              DEFAULT NULL COMMENT '首次跟进时间',
  `last_track_time`    datetime              DEFAULT NULL COMMENT '最近跟进时间',
  `next_track_time`    datetime              DEFAULT NULL COMMENT '下次跟进时间',
  `enroll_time`        datetime              DEFAULT NULL COMMENT '首次报名时间',
  `tags`               varchar(200)          DEFAULT NULL COMMENT '标签，逗号分隔',
  `remark`             varchar(500)          DEFAULT NULL COMMENT '备注',
  `points`             int          NOT NULL DEFAULT 0 COMMENT '积分（P1 启用）',
  `creator`            varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time`        datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`            varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time`        datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`            bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`          bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_student_no` (`tenant_id`, `student_no`),
  KEY `idx_tenant_mobile` (`tenant_id`, `mobile`),
  KEY `idx_tenant_status_track` (`tenant_id`, `status`, `track_user_id`),
  KEY `idx_tenant_next_track` (`tenant_id`, `next_track_time`),
  KEY `idx_tenant_create_time` (`tenant_id`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-学员';

-- -------------------------------------------------------------
-- 2. 监护人
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_student_guardian` (
  `id`          bigint      NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id`  bigint      NOT NULL COMMENT '学员编号',
  `name`        varchar(50) NOT NULL COMMENT '监护人姓名',
  `relation`    varchar(20) NOT NULL COMMENT '关系（字典 edu_guardian_relation）',
  `mobile`      varchar(20) NOT NULL COMMENT '手机号',
  `is_primary`  bit(1)      NOT NULL DEFAULT b'0' COMMENT '是否主联系人',
  `remark`      varchar(200)         DEFAULT NULL COMMENT '备注',
  `creator`     varchar(64)          DEFAULT '' COMMENT '创建者',
  `create_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)          DEFAULT '' COMMENT '更新者',
  `update_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)      NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint      NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-学员监护人';

-- -------------------------------------------------------------
-- 3. 跟进记录
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_follow_up` (
  `id`            bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id`    bigint        NOT NULL COMMENT '学员编号',
  `type`          varchar(20)   NOT NULL COMMENT '跟进方式（字典 edu_follow_type）',
  `stage`         varchar(20)            DEFAULT NULL COMMENT '跟进阶段（字典 edu_follow_stage）',
  `content`       varchar(1000)          DEFAULT NULL COMMENT '沟通内容',
  `planned_time`  datetime               DEFAULT NULL COMMENT '计划下次跟进时间',
  `finish_time`   datetime               DEFAULT NULL COMMENT '完成时间',
  `status`        tinyint       NOT NULL DEFAULT 0 COMMENT '状态：0待跟进 1已完成 2已取消',
  `track_user_id` bigint                 DEFAULT NULL COMMENT '跟进人',
  `course_id`     bigint                 DEFAULT NULL COMMENT '关联课程',
  `next_remark`   varchar(500)           DEFAULT NULL COMMENT '下次跟进备注',
  `images`        varchar(2000)          DEFAULT NULL COMMENT '图片 JSON 数组',
  `creator`       varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`   datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`       varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`   datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`       bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`     bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_student_time` (`tenant_id`, `student_id`, `create_time`),
  KEY `idx_tenant_status_plan` (`tenant_id`, `status`, `planned_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-跟进记录';

-- -------------------------------------------------------------
-- 4. 试听
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_trial` (
  `id`          bigint      NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id`  bigint      NOT NULL COMMENT '学员编号',
  `course_id`   bigint      NOT NULL COMMENT '试听课程',
  `class_id`    bigint               DEFAULT NULL COMMENT '试听班级',
  `lesson_id`   bigint               DEFAULT NULL COMMENT '关联课次',
  `trial_date`  date        NOT NULL COMMENT '试听日期',
  `start_time`  time        NOT NULL COMMENT '开始时间',
  `end_time`    time        NOT NULL COMMENT '结束时间',
  `teacher_id`  bigint               DEFAULT NULL COMMENT '试听老师',
  `status`      tinyint     NOT NULL DEFAULT 0 COMMENT '状态：0已预约 1已体验 2已过期 3已取消',
  `converted`   bit(1)      NOT NULL DEFAULT b'0' COMMENT '是否转化报名',
  `remark`      varchar(500)         DEFAULT NULL COMMENT '备注',
  `creator`     varchar(64)          DEFAULT '' COMMENT '创建者',
  `create_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)          DEFAULT '' COMMENT '更新者',
  `update_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)      NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint      NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`),
  KEY `idx_tenant_date` (`tenant_id`, `trial_date`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-试听';

-- -------------------------------------------------------------
-- 5. 老师
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_teacher` (
  `id`          bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id`     bigint                DEFAULT NULL COMMENT '关联系统用户',
  `name`        varchar(50)  NOT NULL COMMENT '姓名',
  `mobile`      varchar(20)  NOT NULL COMMENT '手机号',
  `gender`      tinyint      NOT NULL DEFAULT 0 COMMENT '性别：0未知 1男 2女',
  `avatar`      varchar(512)          DEFAULT NULL COMMENT '头像',
  `subject`     varchar(100)          DEFAULT NULL COMMENT '科目（字典 edu_subject，多选逗号分隔）',
  `intro`       varchar(500)          DEFAULT NULL COMMENT '简介',
  `sort`        int          NOT NULL DEFAULT 0 COMMENT '排序',
  `status`      tinyint      NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `creator`     varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_user` (`tenant_id`, `user_id`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-老师';

-- -------------------------------------------------------------
-- 6. 课程
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_course` (
  `id`             bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name`           varchar(100)  NOT NULL COMMENT '课程名称',
  `code`           varchar(50)            DEFAULT NULL COMMENT '课程编码，租户内唯一',
  `class_type`     tinyint       NOT NULL DEFAULT 2 COMMENT '班型：1一对一 2班课',
  `deduct_mode`    tinyint       NOT NULL DEFAULT 1 COMMENT '扣课方式：1按课时 2按天',
  `total_lessons`  decimal(6,1)  NOT NULL DEFAULT 0.0 COMMENT '标准总课时',
  `lesson_minutes` int           NOT NULL DEFAULT 45 COMMENT '单次课时长（分钟）',
  `unit_price`     decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '课时单价',
  `valid_days`     int           NOT NULL DEFAULT 0 COMMENT '有效期天数，0=永久',
  `status`         tinyint       NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `sort`           int           NOT NULL DEFAULT 0 COMMENT '排序',
  `description`    varchar(500)           DEFAULT NULL COMMENT '课程说明',
  `creator`        varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`    datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`        varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`    datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`        bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`      bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_code` (`tenant_id`, `code`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-课程';

-- -------------------------------------------------------------
-- 7. 班级
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_class` (
  `id`                 bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `course_id`          bigint       NOT NULL COMMENT '课程编号',
  `name`               varchar(100) NOT NULL COMMENT '班级名称',
  `teacher_id`         bigint                DEFAULT NULL COMMENT '班主任/授课老师',
  `classroom`          varchar(50)           DEFAULT NULL COMMENT '教室',
  `capacity`           int          NOT NULL DEFAULT 20 COMMENT '容量',
  `planned_start_date` date                  DEFAULT NULL COMMENT '计划开班日期',
  `planned_end_date`   date                  DEFAULT NULL COMMENT '计划结班日期',
  `status`             tinyint      NOT NULL DEFAULT 0 COMMENT '状态：0招生中 1开课中 2已结课 3已取消',
  `creator`            varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time`        datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`            varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time`        datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`            bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`          bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_course` (`tenant_id`, `course_id`),
  KEY `idx_tenant_status` (`tenant_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-班级';

-- -------------------------------------------------------------
-- 8. 班级学员
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_class_student` (
  `id`          bigint   NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id`    bigint   NOT NULL COMMENT '班级编号',
  `student_id`  bigint   NOT NULL COMMENT '学员编号',
  `join_date`   date     NOT NULL COMMENT '入班日期',
  `quit_date`   date              DEFAULT NULL COMMENT '退班/转班日期',
  `status`      tinyint  NOT NULL DEFAULT 1 COMMENT '状态：1在读 2已转班 3已退班',
  `creator`     varchar(64)       DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)       DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)   NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint   NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_class_student` (`tenant_id`, `class_id`, `student_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-班级学员';

-- -------------------------------------------------------------
-- 9. 课次
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_lesson` (
  `id`          bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `class_id`    bigint       NOT NULL COMMENT '班级编号',
  `course_id`   bigint       NOT NULL COMMENT '课程编号（冗余）',
  `teacher_id`  bigint                DEFAULT NULL COMMENT '授课老师',
  `classroom`   varchar(50)           DEFAULT NULL COMMENT '教室',
  `lesson_date` date         NOT NULL COMMENT '上课日期',
  `start_time`  time         NOT NULL COMMENT '开始时间',
  `end_time`    time         NOT NULL COMMENT '结束时间',
  `seq_no`      int                   DEFAULT NULL COMMENT '第几次课',
  `status`      tinyint      NOT NULL DEFAULT 0 COMMENT '状态：0待上课 1已上课 2已取消 3已调课',
  `source`      tinyint      NOT NULL DEFAULT 1 COMMENT '来源：1手工 2批量 3调课',
  `remark`      varchar(500)          DEFAULT NULL COMMENT '备注',
  `creator`     varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_class_date` (`tenant_id`, `class_id`, `lesson_date`),
  KEY `idx_tenant_teacher_date` (`tenant_id`, `teacher_id`, `lesson_date`),
  KEY `idx_tenant_date_status` (`tenant_id`, `lesson_date`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-课次';

-- -------------------------------------------------------------
-- 10. 点名
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_attendance` (
  `id`             bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `lesson_id`      bigint       NOT NULL COMMENT '课次编号',
  `class_id`       bigint       NOT NULL COMMENT '班级编号（冗余）',
  `student_id`     bigint       NOT NULL COMMENT '学员编号',
  `status`         tinyint      NOT NULL DEFAULT 0 COMMENT '状态：0未点名 1出勤 2缺勤 3请假 4补课',
  `check_time`     datetime              DEFAULT NULL COMMENT '点名时间',
  `operator_id`    bigint                DEFAULT NULL COMMENT '操作人',
  `source`         tinyint      NOT NULL DEFAULT 1 COMMENT '来源：1老师 2前台 3导入',
  `consume_status` tinyint      NOT NULL DEFAULT 0 COMMENT '课消状态：0未扣 1已扣 2已撤销',
  `remark`         varchar(200)          DEFAULT NULL COMMENT '备注',
  `creator`        varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time`    datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`        varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time`    datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`        bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`      bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_lesson_student` (`tenant_id`, `lesson_id`, `student_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`),
  KEY `idx_tenant_class` (`tenant_id`, `class_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-点名';

-- -------------------------------------------------------------
-- 11. 课时账户
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_student_course` (
  `id`                bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id`        bigint        NOT NULL COMMENT '学员编号',
  `course_id`         bigint        NOT NULL COMMENT '课程编号',
  `order_id`          bigint        NOT NULL COMMENT '来源订单',
  `order_item_id`     bigint        NOT NULL COMMENT '来源订单明细',
  `purchased_lessons` decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '购买课时',
  `gift_lessons`      decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '赠送课时',
  `consumed_lessons`  decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '已消耗课时',
  `refunded_lessons`  decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '退费作废课时',
  `expired_lessons`   decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '过期作废课时',
  `remaining_lessons` decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '剩余课时',
  `negative_since`    date                   DEFAULT NULL COMMENT '首次转负日期，余额回正时清空（FR-01 欠课时清单用）',
  `valid_from`        date                   DEFAULT NULL COMMENT '有效期起',
  `valid_to`          date                   DEFAULT NULL COMMENT '有效期止，空=永久',
  `deduct_mode`       tinyint       NOT NULL DEFAULT 1 COMMENT '扣课方式：1按课时 2按天',
  `unit_price`        decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '实付单价',
  `status`            tinyint       NOT NULL DEFAULT 1 COMMENT '状态：1有效 2已耗尽 3已过期 4已退 5冻结',
  `version`           int           NOT NULL DEFAULT 0 COMMENT '乐观锁版本',
  `creator`           varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`       datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`           varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`       datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`           bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`         bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`),
  KEY `idx_tenant_order` (`tenant_id`, `order_id`),
  KEY `idx_tenant_valid_to` (`tenant_id`, `valid_to`, `status`),
  KEY `idx_tenant_remaining` (`tenant_id`, `remaining_lessons`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-学员课时账户';

-- -------------------------------------------------------------
-- 12. 课消流水（只追加）
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_lesson_consume` (
  `id`                bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_course_id` bigint       NOT NULL COMMENT '课时账户编号',
  `student_id`        bigint       NOT NULL COMMENT '学员编号（冗余）',
  `course_id`         bigint       NOT NULL COMMENT '课程编号（冗余）',
  `class_id`          bigint                DEFAULT NULL COMMENT '班级编号',
  `lesson_id`         bigint                DEFAULT NULL COMMENT '课次编号',
  `attendance_id`     bigint                DEFAULT NULL COMMENT '点名编号',
  `type`              tinyint      NOT NULL COMMENT '类型：0购买 1上课扣减 2撤销 3调整 4赠送 5退费 6过期',
  `lessons`           decimal(8,1) NOT NULL COMMENT '变动课时，有符号：增为正、扣为负',
  `before_lessons`    decimal(8,1) NOT NULL COMMENT '变动前余额',
  `after_lessons`     decimal(8,1) NOT NULL COMMENT '变动后余额',
  `occurred_time`     datetime     NOT NULL COMMENT '发生时间',
  `operator_id`       bigint                DEFAULT NULL COMMENT '操作人',
  `remark`            varchar(500)          DEFAULT NULL COMMENT '备注',
  `revoke_of_id`      bigint                DEFAULT NULL COMMENT '被撤销的原流水编号',
  `status`            tinyint      NOT NULL DEFAULT 1 COMMENT '状态：1有效 2已撤销',
  `active_attendance_id` bigint GENERATED ALWAYS AS (if(`status` = 1, `attendance_id`, NULL)) STORED COMMENT '有效行点名ID：仅 status=1 时等于 attendance_id，用于部分唯一',
  `creator`           varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time`       datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`           varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time`       datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`           bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`         bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_active_attendance_type` (`tenant_id`, `active_attendance_id`, `type`),
  KEY `idx_tenant_account_time` (`tenant_id`, `student_course_id`, `occurred_time`),
  KEY `idx_tenant_student_time` (`tenant_id`, `student_id`, `occurred_time`),
  KEY `idx_tenant_type_time` (`tenant_id`, `type`, `occurred_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-课消流水';

-- -------------------------------------------------------------
-- 13. 订单
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_order` (
  `id`                bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `order_no`          varchar(32)   NOT NULL COMMENT '订单号，租户内唯一',
  `student_id`        bigint        NOT NULL COMMENT '学员编号',
  `type`              tinyint       NOT NULL DEFAULT 1 COMMENT '类型：1新报 2续费 3办卡 4物品 5费用',
  `source`            tinyint       NOT NULL DEFAULT 1 COMMENT '来源：1前台 2导入 3其他',
  `status`            tinyint       NOT NULL DEFAULT 0 COMMENT '状态：0待收款 1部分收款 2已收款 3部分退费 4已退费 5已取消',
  `total_amount`      decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '明细合计',
  `discount_amount`   decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '整单折扣',
  `receivable_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '应收金额',
  `paid_amount`       decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '已收金额',
  `refund_amount`     decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '已退金额',
  `salesperson_id`    bigint                 DEFAULT NULL COMMENT '业绩归属人',
  `deal_time`         datetime      NOT NULL COMMENT '成交时间',
  `remark`            varchar(500)           DEFAULT NULL COMMENT '对外备注',
  `internal_remark`   varchar(500)           DEFAULT NULL COMMENT '对内备注',
  `attachments`       varchar(2000)          DEFAULT NULL COMMENT '附件 JSON 数组',
  `client_token`      varchar(64)            DEFAULT NULL COMMENT '幂等键',
  `creator`           varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`       datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`           varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`       datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`           bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`         bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_order_no` (`tenant_id`, `order_no`),
  UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`),
  KEY `idx_tenant_status_time` (`tenant_id`, `status`, `deal_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-订单';

-- -------------------------------------------------------------
-- 14. 订单明细
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_order_item` (
  `id`              bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `order_id`        bigint        NOT NULL COMMENT '订单编号',
  `item_type`       tinyint       NOT NULL DEFAULT 1 COMMENT '类型：1课程 2物品 3费用 4套餐 5储值卡',
  `ref_id`          bigint                 DEFAULT NULL COMMENT '课程/物品编号',
  `name`            varchar(100)  NOT NULL COMMENT '名称快照',
  `unit_price`      decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '单价',
  `quantity`        decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT '数量（课程=课时数）',
  `gift_quantity`   decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT '赠送数量',
  `discount_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '明细折扣',
  `amount`          decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '金额=单价×数量−折扣',
  `deduct_mode`     tinyint                DEFAULT NULL COMMENT '扣课方式快照',
  `valid_from`      date                   DEFAULT NULL COMMENT '有效期起',
  `valid_to`        date                   DEFAULT NULL COMMENT '有效期止',
  `snapshot`        varchar(1000)          DEFAULT NULL COMMENT '商品快照 JSON',
  `creator`         varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`     datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`         varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`     datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`         bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`       bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_order` (`tenant_id`, `order_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-订单明细';

-- -------------------------------------------------------------
-- 15. 收款
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_payment` (
  `id`             bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `payment_no`     varchar(32)   NOT NULL COMMENT '收款单号',
  `order_id`       bigint        NOT NULL COMMENT '订单编号',
  `student_id`     bigint        NOT NULL COMMENT '学员编号',
  `amount`         decimal(12,2) NOT NULL COMMENT '收款金额',
  `method`         tinyint       NOT NULL DEFAULT 1 COMMENT '方式：1现金 2微信 3支付宝 4POS 5银行转账 6其他',
  `paid_time`      datetime      NOT NULL COMMENT '到账时间',
  `operator_id`    bigint                 DEFAULT NULL COMMENT '经办人',
  `status`         tinyint       NOT NULL DEFAULT 1 COMMENT '状态：1有效 2部分退款 3全额退款',
  `transaction_no` varchar(64)            DEFAULT NULL COMMENT '外部流水号',
  `remark`         varchar(500)           DEFAULT NULL COMMENT '备注',
  `client_token`   varchar(64)            DEFAULT NULL COMMENT '幂等键',
  `creator`        varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`    datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`        varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`    datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`        bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`      bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_payment_no` (`tenant_id`, `payment_no`),
  UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`),
  KEY `idx_tenant_order` (`tenant_id`, `order_id`),
  KEY `idx_tenant_paid_time` (`tenant_id`, `paid_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-收款';

-- -------------------------------------------------------------
-- 16. 退费
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_refund` (
  `id`           bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `refund_no`    varchar(32)   NOT NULL COMMENT '退费单号',
  `order_id`     bigint        NOT NULL COMMENT '订单编号',
  `payment_id`   bigint                 DEFAULT NULL COMMENT '原收款编号',
  `student_id`   bigint        NOT NULL COMMENT '学员编号',
  `amount`       decimal(12,2) NOT NULL COMMENT '退费金额',
  `lessons`      decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '冲减课时',
  `reason`       varchar(500)  NOT NULL COMMENT '退费原因',
  `refund_time`  datetime      NOT NULL COMMENT '退费时间',
  `operator_id`  bigint                 DEFAULT NULL COMMENT '经办人',
  `status`       tinyint       NOT NULL DEFAULT 1 COMMENT '状态：0待确认 1已退款 2已撤销',
  `client_token` varchar(64)            DEFAULT NULL COMMENT '幂等键',
  `creator`      varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`  datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`      varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`  datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`      bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`    bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_refund_no` (`tenant_id`, `refund_no`),
  UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`),
  KEY `idx_tenant_order` (`tenant_id`, `order_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-退费';

-- -------------------------------------------------------------
-- 17. 对账批次
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_reconcile_batch` (
  `id`              bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `period`          char(7)       NOT NULL COMMENT '月份 yyyy-MM',
  `status`          tinyint       NOT NULL DEFAULT 0 COMMENT '状态：0已生成 1已确认 2已锁定',
  `account_count`   int           NOT NULL DEFAULT 0 COMMENT '账户数',
  `diff_count`      int           NOT NULL DEFAULT 0 COMMENT '差异账户数',
  `balance_lessons` decimal(12,1) NOT NULL DEFAULT 0.0 COMMENT '期末余额合计',
  `generated_time`  datetime               DEFAULT NULL COMMENT '生成时间',
  `confirmed_by`    bigint                 DEFAULT NULL COMMENT '确认人',
  `confirmed_time`  datetime               DEFAULT NULL COMMENT '确认时间',
  `creator`         varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`     datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`         varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`     datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`         bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`       bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_period` (`tenant_id`, `period`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-课时对账批次';

-- -------------------------------------------------------------
-- 18. 对账快照
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_reconcile_snapshot` (
  `id`                bigint        NOT NULL AUTO_INCREMENT COMMENT '编号',
  `period`            char(7)       NOT NULL COMMENT '月份 yyyy-MM',
  `student_id`        bigint        NOT NULL COMMENT '学员编号',
  `course_id`         bigint        NOT NULL COMMENT '课程编号',
  `student_course_id` bigint        NOT NULL COMMENT '课时账户编号',
  `begin_lessons`     decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '期初课时',
  `end_lessons`       decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '期末课时',
  `purchased`         decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '当月购买',
  `gifted`            decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '当月赠送',
  `consumed`          decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '当月消耗',
  `refunded`          decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '当月退费',
  `expired`           decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '当月过期',
  `diff_lessons`      decimal(8,1)  NOT NULL DEFAULT 0.0 COMMENT '差额',
  `creator`           varchar(64)            DEFAULT '' COMMENT '创建者',
  `create_time`       datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`           varchar(64)            DEFAULT '' COMMENT '更新者',
  `update_time`       datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`           bit(1)        NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`         bigint        NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_period_account` (`tenant_id`, `period`, `student_course_id`),
  KEY `idx_tenant_period` (`tenant_id`, `period`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-课时对账快照';

-- -------------------------------------------------------------
-- 19. 教育配置（租户级）
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_tenant_config` (
  `id`          bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `config_key`  varchar(100) NOT NULL COMMENT '配置键',
  `value`       varchar(500) NOT NULL COMMENT '配置值',
  `remark`      varchar(500)          DEFAULT NULL COMMENT '说明',
  `creator`     varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_key` (`tenant_id`, `config_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-租户配置';

-- -------------------------------------------------------------
-- 20. 导入日志
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_import_log` (
  `id`           bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `biz_type`     varchar(50)  NOT NULL COMMENT '业务类型：student/order/account',
  `file_name`    varchar(255)          DEFAULT NULL COMMENT '文件名',
  `file_url`     varchar(512)          DEFAULT NULL COMMENT '文件地址',
  `total_rows`   int          NOT NULL DEFAULT 0 COMMENT '总行数',
  `success_rows` int          NOT NULL DEFAULT 0 COMMENT '成功行数',
  `fail_rows`    int          NOT NULL DEFAULT 0 COMMENT '失败行数',
  `fail_detail`  text                   DEFAULT NULL COMMENT '失败明细 JSON',
  `status`       tinyint      NOT NULL DEFAULT 0 COMMENT '状态：0处理中 1成功 2部分失败 3失败',
  `operator_id`  bigint                DEFAULT NULL COMMENT '操作人',
  `creator`      varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time`  datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`      varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time`  datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`      bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`    bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_biz_time` (`tenant_id`, `biz_type`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-导入日志';

-- -------------------------------------------------------------
-- 21. 教育字典类型（租户级，替代全局 system_dict_type）
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_dict_type` (
  `id`          bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name`        varchar(100) NOT NULL COMMENT '字典名称',
  `type`        varchar(100) NOT NULL COMMENT '字典类型',
  `status`      tinyint      NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `remark`      varchar(500)          DEFAULT NULL COMMENT '备注',
  `creator`     varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_type` (`tenant_id`, `type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-字典类型（租户级）';

-- -------------------------------------------------------------
-- 22. 教育字典数据（租户级，替代全局 system_dict_data）
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `edu_dict_data` (
  `id`          bigint       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `sort`        int          NOT NULL DEFAULT 0 COMMENT '排序',
  `label`       varchar(100) NOT NULL COMMENT '字典标签',
  `value`       varchar(100) NOT NULL COMMENT '字典键值',
  `dict_type`   varchar(100) NOT NULL COMMENT '字典类型',
  `status`      tinyint      NOT NULL DEFAULT 0 COMMENT '状态：0启用 1停用',
  `color_type`  varchar(100)          DEFAULT '' COMMENT '颜色类型',
  `css_class`   varchar(100)          DEFAULT '' COMMENT 'CSS 样式',
  `remark`      varchar(500)          DEFAULT NULL COMMENT '备注',
  `creator`     varchar(64)           DEFAULT '' COMMENT '创建者',
  `create_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     varchar(64)           DEFAULT '' COMMENT '更新者',
  `update_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     bit(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id`   bigint       NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_type_value` (`tenant_id`, `dict_type`, `value`),
  KEY `idx_tenant_type` (`tenant_id`, `dict_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='教育-字典数据（租户级）';

-- =============================================================
-- 开发环境回滚（生产禁止直接执行）
-- =============================================================
-- DROP TABLE IF EXISTS `edu_dict_data`;
-- DROP TABLE IF EXISTS `edu_dict_type`;
-- DROP TABLE IF EXISTS `edu_import_log`;
-- DROP TABLE IF EXISTS `edu_tenant_config`;
-- DROP TABLE IF EXISTS `edu_reconcile_snapshot`;
-- DROP TABLE IF EXISTS `edu_reconcile_batch`;
-- DROP TABLE IF EXISTS `edu_refund`;
-- DROP TABLE IF EXISTS `edu_payment`;
-- DROP TABLE IF EXISTS `edu_order_item`;
-- DROP TABLE IF EXISTS `edu_order`;
-- DROP TABLE IF EXISTS `edu_lesson_consume`;
-- DROP TABLE IF EXISTS `edu_student_course`;
-- DROP TABLE IF EXISTS `edu_attendance`;
-- DROP TABLE IF EXISTS `edu_lesson`;
-- DROP TABLE IF EXISTS `edu_class_student`;
-- DROP TABLE IF EXISTS `edu_class`;
-- DROP TABLE IF EXISTS `edu_course`;
-- DROP TABLE IF EXISTS `edu_teacher`;
-- DROP TABLE IF EXISTS `edu_trial`;
-- DROP TABLE IF EXISTS `edu_follow_up`;
-- DROP TABLE IF EXISTS `edu_student_guardian`;
-- DROP TABLE IF EXISTS `edu_student`;
