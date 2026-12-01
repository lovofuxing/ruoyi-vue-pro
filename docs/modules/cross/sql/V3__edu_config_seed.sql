-- =============================================================
-- 教育模块租户配置种子 V3（20 项）
-- 目标表：edu_tenant_config（租户表，含 tenant_id）
-- 可重复执行：ON DUPLICATE KEY UPDATE 只刷 remark，不覆盖租户改过的 value
-- 用法：SET @tenant_id = <租户编号>; 或由开通初始化接口 API-124 调用
-- 本脚本尚未在任何数据库执行
-- =============================================================

SET NAMES utf8mb4;

SET @tenant_id = 1;

INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('account.deduct.order','扣课与账户','expire_first','批次扣减顺序：先到期 / 先入账','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('account.gift.deduct-last','扣课与账户','true','赠课批次是否最后扣','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('attendance.allow-negative','扣课与账户','true','余额不足时是否允许扣成负数','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('account.expire.auto','扣课与账户','true','到期批次是否由每日任务自动作废','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('student.pool.enabled','线索与公有池','true','是否启用公有池','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('student.recycle.days','线索与公有池','15','无跟进多少天自动回收','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('lesson.conflict.mode','排课与冲突','all_warn','排课冲突处理档位','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('lesson.advance-days','排课与冲突','30','可提前排课的天数上限','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('class.default-capacity','班级容量','20','新建班级默认容量','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('order.allow-partial-pay','订单与收款','true','是否允许部分收款','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('order.auto-create-account','订单与收款','true','收款后是否自动建账户与批次','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('order.sale-mode.strict','订单与收款','true','是否强制售卖形态互斥','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('refund.need-approve','退费','false','退费是否需要二次确认','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('refund.max-days','退费','90','成交后多少天内可退费','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('refund.base','退费','paid','退费基数：实收 / 应收','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('trial.remind.hours','试听提醒','24','试听前多少小时提醒','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('reservation.self.enabled','约课设置','true','是否开放分享链接自助约课','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('reservation.max-advance-days','约课设置','30','可提前多少天约课','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('reservation.cancel-before-hours','约课设置','4','开课前多少小时停止取消','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('dashboard.show-finance','工作台展示','edu_principal:all,edu_finance:all,edu_consultant:self','财务卡片可见范围','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);

-- 校验：SELECT COUNT(*) FROM edu_tenant_config WHERE tenant_id = @tenant_id;  -- 期望 20
