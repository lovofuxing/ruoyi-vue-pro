-- =============================================================
-- 教育模块租户配置种子 V4（模板）
-- 目标表：edu_tenant_config（租户表，带 tenant_id）
-- 可重复执行：以 (tenant_id, config_key) 唯一键做 ON DUPLICATE KEY UPDATE，
--             已存在的值不会被覆盖（只在缺失时插入默认值）
-- 用法：
--   1) 新租户开通后执行：SET @tenant_id = <新租户编号>;
--   2) 或由开通流程代码调用 EduConfigService#initDefault(tenantId)
-- 本脚本尚未在任何数据库执行
-- =============================================================

SET NAMES utf8mb4;

-- 示例：给租户 1 初始化默认配置（实际执行时替换为新租户编号）
SET @tenant_id = 1;

INSERT INTO `edu_tenant_config` (`config_key`,`value`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES
('student.no.rule','S{yyyyMMdd}{seq4}','学员编号规则','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('attendance.absent.deduct','true','缺勤是否扣课','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('attendance.leave.deduct','false','请假是否扣课','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('attendance.makeup.deduct','false','补课是否扣课','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('attendance.allow-negative','true','是否允许扣成负课时','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('account.deduct.order','expire_first','非赠课批次排序：expire_first/purchase_first（gift_first 已废弃，判定链见 03-functional-spec §7.5）','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('account.gift.deduct-last','true','赠课整批最后扣，与 account.deduct.order 组成三步判定链','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('order.allow-partial-pay','true','是否允许部分收款','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('order.auto-create-account','true','收满是否自动生成课时账户','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('refund.need-approve','false','退费是否需要审批','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('refund.max-days','90','可退费天数，0=不限；默认 90 天，超期走线下特批','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('class.default-capacity','20','班级默认容量','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('lesson.conflict.mode','all_warn','排课冲突处理：all_warn/all_hard/teacher_hard（D-09 默认只警告）','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('student.recycle.days','15','未跟进回收天数，0=关闭','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('student.pool.enabled','true','是否启用公有池','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('trial.remind.hours','24','试听提前提醒小时数（本轮只有站内提醒）','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('dashboard.show-finance','edu_principal:all,edu_finance:all,edu_consultant:self','工作台金额可见矩阵：逗号分隔 角色:范围（all/none/self），空串=全员不显示','admin',NOW(),'admin',NOW(),b'0',@tenant_id)
ON DUPLICATE KEY UPDATE `remark`=VALUES(`remark`),`updater`='admin',`update_time`=NOW();

-- =============================================================
-- 说明：
--   1) ON DUPLICATE KEY UPDATE 只刷新 remark，不覆盖 value，
--      避免重跑脚本把租户改过的配置改回默认值。
--   2) 代码侧 EduConfigKeyEnum 持有同一份默认值，库中缺失时返回默认值，
--      因此「不执行本脚本」也不会导致功能不可用。
-- 校验：
-- SELECT COUNT(*) FROM edu_tenant_config WHERE tenant_id = @tenant_id AND deleted = b'0';
-- 期望：17
-- =============================================================
