-- =============================================================
-- 教育模块租户配置种子 V3（18 项）
-- 目标表：edu_tenant_config（租户表，含 tenant_id）
-- 可重复执行：ON DUPLICATE KEY UPDATE 只刷 remark，不覆盖租户改过的 value
-- 用法：SET @tenant_id = <租户编号>; 或由开通初始化接口 API-118 调用
-- 本脚本尚未在任何数据库执行
-- =============================================================

SET NAMES utf8mb4;

SET @tenant_id = 1;

INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('student.no.rule','{yyyy}{seq4}','编号规则','学员编号生成规则，改后只对新学员生效','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('account.deduct.order','expire_first','扣课与账户','批次扣减顺序：先到期 / 先入账','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('account.gift.deduct-last','true','扣课与账户','赠课批次是否最后扣','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('attendance.allow-negative','true','扣课与账户','余额不足时是否允许扣成负数','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('account.expire.auto','true','扣课与账户','到期批次是否由每日任务自动作废','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('student.pool.enabled','true','线索与公有池','是否启用公有池','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('student.recycle.days','15','线索与公有池','无跟进多少天自动回收','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('lesson.conflict.mode','all_warn','排课与冲突','排课冲突处理档位','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('lesson.advance-days','30','排课与冲突','可提前排课的天数上限','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('class.default-capacity','20','班级容量','新建班级默认容量','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('order.allow-partial-pay','true','订单与收款','是否允许部分收款','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('order.auto-create-account','true','订单与收款','收款后是否自动建账户与批次','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('order.sale-mode.strict','true','订单与收款','是否强制售卖形态互斥','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('refund.need-approve','false','退费','退费是否需要二次确认','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('refund.max-days','90','退费','成交后多少天内可退费','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('refund.base','paid','退费','退费基数：实收 / 应收','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('trial.remind.hours','24','试听提醒','试听前多少小时提醒','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);
INSERT INTO `edu_tenant_config` (`config_key`,`config_group`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES ('dashboard.show-finance','edu_principal:all,edu_finance:all,edu_consultant:self','工作台展示','财务卡片可见范围','admin',NOW(),'admin',NOW(),b'0',@tenant_id) ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`);

-- 校验：SELECT COUNT(*) FROM edu_tenant_config WHERE tenant_id = @tenant_id;  -- 期望 18
