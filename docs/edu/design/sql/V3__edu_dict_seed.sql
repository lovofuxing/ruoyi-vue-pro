-- =============================================================
-- 教育模块字典种子 V3
-- 目标表：system_dict_type / system_dict_data（均为全局表）
-- 可重复执行：以主键 id 做 ON DUPLICATE KEY UPDATE
-- ID 预留：字典类型 700-707，字典数据 3200-3299
--         （上游 system_dict_type AUTO_INCREMENT=628、
--           system_dict_data AUTO_INCREMENT=3020，均已避开）
-- 注意：全局字典 = 所有租户共享同一套选项。若需租户自定义，
--       见 docs/edu/design/06-boundaries-and-decisions.md 的 D9。
-- 本脚本尚未在任何数据库执行
-- =============================================================

SET NAMES utf8mb4;

-- -------------------------------------------------------------
-- 字典类型
-- -------------------------------------------------------------
INSERT INTO `system_dict_type` (`id`,`name`,`type`,`status`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`) VALUES
(700,'教育-学员来源','edu_student_source',0,'教育模块：学员来源渠道','admin',NOW(),'admin',NOW(),b'0'),
(701,'教育-意向级别','edu_intention_level',0,'教育模块：学员意向级别','admin',NOW(),'admin',NOW(),b'0'),
(702,'教育-监护关系','edu_guardian_relation',0,'教育模块：监护人与学员关系','admin',NOW(),'admin',NOW(),b'0'),
(703,'教育-跟进方式','edu_follow_type',0,'教育模块：跟进沟通方式','admin',NOW(),'admin',NOW(),b'0'),
(704,'教育-跟进阶段','edu_follow_stage',0,'教育模块：销售跟进阶段','admin',NOW(),'admin',NOW(),b'0'),
(705,'教育-就读年级','edu_grade',0,'教育模块：学员就读年级','admin',NOW(),'admin',NOW(),b'0'),
(706,'教育-科目','edu_subject',0,'教育模块：课程科目','admin',NOW(),'admin',NOW(),b'0'),
(707,'教育-收款方式','edu_pay_method',0,'教育模块：收款支付方式','admin',NOW(),'admin',NOW(),b'0')
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`type`=VALUES(`type`),`status`=0,`deleted`=b'0';

-- -------------------------------------------------------------
-- 字典数据
-- -------------------------------------------------------------
INSERT INTO `system_dict_data` (`id`,`sort`,`label`,`value`,`dict_type`,`status`,`color_type`,`css_class`,`remark`,`creator`,`create_time`,`updater`,`update_time`,`deleted`) VALUES
-- 学员来源
(3200,1,'地推','地推','edu_student_source',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3201,2,'转介绍','转介绍','edu_student_source',0,'success','','','admin',NOW(),'admin',NOW(),b'0'),
(3202,3,'线上咨询','线上','edu_student_source',0,'primary','','','admin',NOW(),'admin',NOW(),b'0'),
(3203,4,'到访','到访','edu_student_source',0,'warning','','','admin',NOW(),'admin',NOW(),b'0'),
(3204,5,'其他','其他','edu_student_source',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
-- 意向级别
(3210,1,'A 类（高意向）','A','edu_intention_level',0,'danger','','','admin',NOW(),'admin',NOW(),b'0'),
(3211,2,'B 类（中意向）','B','edu_intention_level',0,'warning','','','admin',NOW(),'admin',NOW(),b'0'),
(3212,3,'C 类（低意向）','C','edu_intention_level',0,'info','','','admin',NOW(),'admin',NOW(),b'0'),
(3213,4,'D 类（无效）','D','edu_intention_level',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
-- 监护关系
(3220,1,'父亲','父','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3221,2,'母亲','母','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3222,3,'祖辈','祖辈','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3223,4,'其他','其他','edu_guardian_relation',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
-- 跟进方式
(3230,1,'电话','电话','edu_follow_type',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3231,2,'微信','微信','edu_follow_type',0,'success','','','admin',NOW(),'admin',NOW(),b'0'),
(3232,3,'到访','到访','edu_follow_type',0,'primary','','','admin',NOW(),'admin',NOW(),b'0'),
(3233,4,'短信','短信','edu_follow_type',0,'info','','','admin',NOW(),'admin',NOW(),b'0'),
(3234,5,'上门','上门','edu_follow_type',0,'warning','','','admin',NOW(),'admin',NOW(),b'0'),
(3235,6,'其他','其他','edu_follow_type',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
-- 跟进阶段
(3240,1,'建立联系','建立联系','edu_follow_stage',0,'info','','','admin',NOW(),'admin',NOW(),b'0'),
(3241,2,'承诺到访','承诺到访','edu_follow_stage',0,'info','','','admin',NOW(),'admin',NOW(),b'0'),
(3242,3,'预约试听','预约试听','edu_follow_stage',0,'warning','','','admin',NOW(),'admin',NOW(),b'0'),
(3243,4,'完成试听','完成试听','edu_follow_stage',0,'primary','','','admin',NOW(),'admin',NOW(),b'0'),
(3244,5,'完成缴费','完成缴费','edu_follow_stage',0,'success','','','admin',NOW(),'admin',NOW(),b'0'),
-- 就读年级
(3250,1,'幼儿园','幼儿园','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3251,2,'一年级','一年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3252,3,'二年级','二年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3253,4,'三年级','三年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3254,5,'四年级','四年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3255,6,'五年级','五年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3256,7,'六年级','六年级','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3257,8,'初一','初一','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3258,9,'初二','初二','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3259,10,'初三','初三','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3260,11,'高一','高一','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3261,12,'高二','高二','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3262,13,'高三','高三','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3263,14,'成人','成人','edu_grade',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
-- 科目
(3270,1,'语文','语文','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3271,2,'数学','数学','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3272,3,'英语','英语','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3273,4,'物理','物理','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3274,5,'化学','化学','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3275,6,'美术','美术','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3276,7,'书法','书法','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3277,8,'音乐','音乐','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3278,9,'体育','体育','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3279,10,'其他','其他','edu_subject',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
-- 收款方式
(3280,1,'现金','1','edu_pay_method',0,'default','','','admin',NOW(),'admin',NOW(),b'0'),
(3281,2,'微信','2','edu_pay_method',0,'success','','','admin',NOW(),'admin',NOW(),b'0'),
(3282,3,'支付宝','3','edu_pay_method',0,'primary','','','admin',NOW(),'admin',NOW(),b'0'),
(3283,4,'POS 刷卡','4','edu_pay_method',0,'info','','','admin',NOW(),'admin',NOW(),b'0'),
(3284,5,'银行转账','5','edu_pay_method',0,'warning','','','admin',NOW(),'admin',NOW(),b'0'),
(3285,6,'其他','6','edu_pay_method',0,'default','','','admin',NOW(),'admin',NOW(),b'0')
ON DUPLICATE KEY UPDATE `sort`=VALUES(`sort`),`label`=VALUES(`label`),`value`=VALUES(`value`),`dict_type`=VALUES(`dict_type`),`status`=0,`deleted`=b'0';

-- =============================================================
-- 校验：
-- SELECT dict_type, COUNT(*) FROM system_dict_data WHERE id BETWEEN 3200 AND 3299 AND deleted=b'0' GROUP BY dict_type;
-- 期望：8 个类型，共 54 条
-- =============================================================
