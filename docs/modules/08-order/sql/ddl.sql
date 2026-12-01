-- 08 订单·收款·退费 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-15 edu_order
CREATE TABLE IF NOT EXISTS `edu_order` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `order_no` varchar(32) NOT NULL COMMENT '订单号，租户内唯一',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `type` tinyint NOT NULL DEFAULT 1 COMMENT '类型：1新报 2续费 3办卡 4物品 5费用',
  `source` tinyint NOT NULL DEFAULT 1 COMMENT '来源：1前台 2导入 3其他',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0待收款 1部分收款 2已收款 3部分退费 4已退费 5已取消',
  `total_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '明细合计',
  `discount_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '整单折扣',
  `receivable_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '应收金额',
  `paid_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '已收金额',
  `refund_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '已退金额',
  `salesperson_id` bigint NULL DEFAULT NULL COMMENT '业绩归属人',
  `deal_time` datetime NOT NULL COMMENT '成交时间',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '对外备注',
  `internal_remark` varchar(500) NULL DEFAULT NULL COMMENT '对内备注',
  `attachments` varchar(2000) NULL DEFAULT NULL COMMENT '附件 JSON 数组',
  `client_token` varchar(64) NULL DEFAULT NULL COMMENT '幂等键',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_order_no` (`tenant_id`, `order_no`),
  UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`),
  KEY `idx_tenant_status_time` (`tenant_id`, `status`, `deal_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='订单';

-- TBL-16 edu_order_item
CREATE TABLE IF NOT EXISTS `edu_order_item` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `order_id` bigint NOT NULL COMMENT '订单编号',
  `item_type` tinyint NOT NULL DEFAULT 1 COMMENT '类型：1课程 2物品 3费用 4套餐 5储值卡',
  `ref_id` bigint NULL DEFAULT NULL COMMENT '课程/物品编号',
  `name` varchar(100) NOT NULL COMMENT '名称快照',
  `unit_price` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '单价',
  `quantity` decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT '数量（课程=课时数）',
  `gift_quantity` decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT '赠送数量',
  `discount_amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '明细折扣',
  `amount` decimal(12,2) NOT NULL DEFAULT 0.00 COMMENT '金额=单价×数量−折扣',
  `deduct_mode` tinyint NULL DEFAULT NULL COMMENT '扣课方式快照',
  `valid_from` date NULL DEFAULT NULL COMMENT '有效期起',
  `valid_to` date NULL DEFAULT NULL COMMENT '有效期止',
  `snapshot` varchar(1000) NULL DEFAULT NULL COMMENT '商品快照 JSON',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `price_id` bigint NULL DEFAULT NULL COMMENT '课程标准收费编号（价目快照来源）',
  `sale_mode` tinyint NULL DEFAULT NULL COMMENT '售卖形态快照：1课时包 2周期班 3一对一',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_order` (`tenant_id`, `order_id`),
  KEY `idx_tenant_price` (`tenant_id`, `price_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='订单明细';

-- TBL-17 edu_payment
CREATE TABLE IF NOT EXISTS `edu_payment` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `payment_no` varchar(32) NOT NULL COMMENT '收款单号',
  `order_id` bigint NOT NULL COMMENT '订单编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `amount` decimal(12,2) NOT NULL COMMENT '收款金额',
  `method` tinyint NOT NULL DEFAULT 1 COMMENT '方式：1现金 2微信 3支付宝 4POS 5银行转账 6其他',
  `paid_time` datetime NOT NULL COMMENT '到账时间',
  `operator_id` bigint NULL DEFAULT NULL COMMENT '经办人',
  `status` tinyint NOT NULL DEFAULT 1 COMMENT '状态：1有效 2部分退款 3全额退款',
  `transaction_no` varchar(64) NULL DEFAULT NULL COMMENT '外部流水号',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '备注',
  `client_token` varchar(64) NULL DEFAULT NULL COMMENT '幂等键',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_payment_no` (`tenant_id`, `payment_no`),
  UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`),
  KEY `idx_tenant_order` (`tenant_id`, `order_id`),
  KEY `idx_tenant_paid_time` (`tenant_id`, `paid_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='收款记录';

-- TBL-18 edu_refund
CREATE TABLE IF NOT EXISTS `edu_refund` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `refund_no` varchar(32) NOT NULL COMMENT '退费单号',
  `order_id` bigint NOT NULL COMMENT '订单编号',
  `payment_id` bigint NULL DEFAULT NULL COMMENT '原收款编号',
  `student_id` bigint NOT NULL COMMENT '学员编号',
  `amount` decimal(12,2) NOT NULL COMMENT '退费金额',
  `lessons` decimal(8,1) NOT NULL DEFAULT 0.0 COMMENT '冲减课时',
  `reason` varchar(500) NOT NULL COMMENT '退费原因',
  `refund_time` datetime NOT NULL COMMENT '退费时间',
  `operator_id` bigint NULL DEFAULT NULL COMMENT '经办人',
  `status` tinyint NOT NULL DEFAULT 1 COMMENT '状态：0待确认 1已退款 2已撤销',
  `client_token` varchar(64) NULL DEFAULT NULL COMMENT '幂等键',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_refund_no` (`tenant_id`, `refund_no`),
  UNIQUE KEY `uk_tenant_client_token` (`tenant_id`, `client_token`),
  KEY `idx_tenant_order` (`tenant_id`, `order_id`),
  KEY `idx_tenant_student` (`tenant_id`, `student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='退费单';
