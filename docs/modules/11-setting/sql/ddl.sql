-- 11 机构设置 建表脚本（MySQL 8.0，utf8mb4_unicode_ci）
-- 只登记 DDL 文本，本轮不在任何数据库执行。
-- 所有表继承 TenantBaseDO：含 tenant_id / deleted / creator / create_time / updater / update_time。

-- TBL-24 edu_tenant_config
CREATE TABLE IF NOT EXISTS `edu_tenant_config` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `config_key` varchar(100) NOT NULL COMMENT '配置键',
  `config_group` varchar(50) NOT NULL DEFAULT '' COMMENT '配置分组：机构设置 / 系统设置',
  `value` varchar(500) NOT NULL COMMENT '配置值',
  `remark` varchar(500) NULL DEFAULT NULL COMMENT '说明',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_key` (`tenant_id`, `config_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='租户教育配置';

-- TBL-25 edu_import_log
CREATE TABLE IF NOT EXISTS `edu_import_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `biz_type` varchar(50) NOT NULL COMMENT '业务类型：student/order/account',
  `file_name` varchar(255) NULL DEFAULT NULL COMMENT '文件名',
  `file_url` varchar(512) NULL DEFAULT NULL COMMENT '文件地址',
  `total_rows` int NOT NULL DEFAULT 0 COMMENT '总行数',
  `success_rows` int NOT NULL DEFAULT 0 COMMENT '成功行数',
  `fail_rows` int NOT NULL DEFAULT 0 COMMENT '失败行数',
  `fail_detail` text NULL DEFAULT NULL COMMENT '失败明细 JSON',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态：0处理中 1成功 2部分失败 3失败',
  `operator_id` bigint NULL DEFAULT NULL COMMENT '操作人',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_biz_time` (`tenant_id`, `biz_type`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='导入日志';

-- TBL-29 edu_holiday
CREATE TABLE IF NOT EXISTS `edu_holiday` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `holiday_date` date NOT NULL COMMENT '停课日期',
  `name` varchar(32) NOT NULL COMMENT '名称',
  `type` tinyint NOT NULL DEFAULT 2 COMMENT '类型：1法定节假日 2机构自定义停课',
  `creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_date` (`tenant_id`, `holiday_date`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='节假日/停课日期';
