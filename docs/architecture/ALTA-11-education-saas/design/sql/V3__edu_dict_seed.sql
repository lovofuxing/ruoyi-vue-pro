-- =============================================================
-- 教育模块字典种子 V3（租户模板）
-- 目标表：edu_dict_type / edu_dict_data（均带 tenant_id，租户级）
-- 背景：审查整改 —— 原设计写全局 system_dict_* 会导致 A 校字典项
--       出现在 B 校下拉，违背机构级隔离。D-12 已定用租户表。
-- 可重复执行：(tenant_id, type) / (tenant_id, dict_type, value) 唯一键
-- 用法：
--   1) SET @tenant_id = <新租户编号>; 再整体执行；
--   2) 或由 EduTenantInitService#init(tenantId) 调用（推荐）
-- 本脚本尚未在任何数据库执行
-- =============================================================

SET NAMES utf8mb4;

SET @tenant_id = 1;

-- -------------------------------------------------------------
-- 字典类型（8 个）
-- -------------------------------------------------------------
INSERT INTO `edu_dict_type` (`name`,`type`,`status`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES
('教育-学员来源','edu_student_source',0,'学员来源渠道','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('教育-意向级别','edu_intention_level',0,'学员意向级别','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('教育-监护关系','edu_guardian_relation',0,'监护人与学员关系','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('教育-跟进方式','edu_follow_type',0,'跟进沟通方式','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('教育-跟进阶段','edu_follow_stage',0,'销售跟进阶段','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('教育-就读年级','edu_grade',0,'学员就读年级','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('教育-科目','edu_subject',0,'课程科目','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
('教育-收款方式','edu_pay_method',0,'收款支付方式','admin',NOW(),'admin',NOW(),b'0',@tenant_id)
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`remark`=VALUES(`remark`),`status`=0,`deleted`=b'0';

-- -------------------------------------------------------------
-- 字典数据（54 条）
-- -------------------------------------------------------------
INSERT INTO `edu_dict_data` (`sort`,`label`,`value`,`dict_type`,`status`,`color_type`,`css_class`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`,`tenant_id`) VALUES
-- 学员来源（5）
(1,'地推','地推','edu_student_source',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'转介绍','转介绍','edu_student_source',0,'success','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'线上咨询','线上','edu_student_source',0,'primary','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'到访','到访','edu_student_source',0,'warning','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(5,'其他','其他','edu_student_source',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
-- 意向级别（4）
(1,'A 类（高意向）','A','edu_intention_level',0,'danger','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'B 类（中意向）','B','edu_intention_level',0,'warning','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'C 类（低意向）','C','edu_intention_level',0,'info','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'D 类（无效）','D','edu_intention_level',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
-- 监护关系（4）
(1,'父亲','父','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'母亲','母','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'祖辈','祖辈','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'其他','其他','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
-- 跟进方式（6）
(1,'电话','电话','edu_follow_type',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'微信','微信','edu_follow_type',0,'success','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'到访','到访','edu_follow_type',0,'primary','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'短信','短信','edu_follow_type',0,'info','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(5,'上门','上门','edu_follow_type',0,'warning','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(6,'其他','其他','edu_follow_type',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
-- 跟进阶段（5）
(1,'建立联系','建立联系','edu_follow_stage',0,'info','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'承诺到访','承诺到访','edu_follow_stage',0,'info','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'预约试听','预约试听','edu_follow_stage',0,'warning','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'完成试听','完成试听','edu_follow_stage',0,'primary','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(5,'完成缴费','完成缴费','edu_follow_stage',0,'success','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
-- 就读年级（14）
(1,'幼儿园','幼儿园','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'一年级','一年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'二年级','二年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'三年级','三年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(5,'四年级','四年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(6,'五年级','五年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(7,'六年级','六年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(8,'初一','初一','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(9,'初二','初二','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(10,'初三','初三','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(11,'高一','高一','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(12,'高二','高二','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(13,'高三','高三','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(14,'成人','成人','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
-- 科目（10）
(1,'语文','语文','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'数学','数学','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'英语','英语','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'物理','物理','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(5,'化学','化学','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(6,'美术','美术','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(7,'书法','书法','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(8,'音乐','音乐','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(9,'体育','体育','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(10,'其他','其他','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
-- 收款方式（6，值与 edu_payment.method 一致）
(1,'现金','1','edu_pay_method',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(2,'微信','2','edu_pay_method',0,'success','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(3,'支付宝','3','edu_pay_method',0,'primary','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(4,'POS 刷卡','4','edu_pay_method',0,'info','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(5,'银行转账','5','edu_pay_method',0,'warning','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id),
(6,'其他','6','edu_pay_method',0,'default','','','admin',NOW(),'admin',NOW(),b'0',@tenant_id)
ON DUPLICATE KEY UPDATE `sort`=VALUES(`sort`),`label`=VALUES(`label`),`dict_type`=VALUES(`dict_type`),`color_type`=VALUES(`color_type`),`status`=0,`deleted`=b'0';

-- =============================================================
-- 校验：
-- SELECT COUNT(DISTINCT dict_type) AS types, COUNT(*) AS items
--   FROM edu_dict_data WHERE tenant_id = @tenant_id AND deleted = b'0';
-- 期望：types=8，items=54
-- =============================================================
