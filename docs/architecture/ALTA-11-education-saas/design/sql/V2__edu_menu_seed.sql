-- =============================================================
-- 教育模块菜单与权限点种子 V2
-- 目标表：system_menu（全局表，无 tenant_id）
-- 可重复执行：INSERT ... ON DUPLICATE KEY UPDATE（以 id 为主键）
-- 警告：改 system_menu 不会自动给租户授权；能否看见由
--       system_tenant_package.menu_ids 决定。
--       改套餐会重写该套餐下所有租户的 TENANT_ADMIN 菜单
--       （TenantPackageServiceImpl.java:63-65），务必谨慎。
-- 本脚本尚未在任何数据库执行
-- =============================================================

SET NAMES utf8mb4;

-- -------------------------------------------------------------
-- 一级目录
-- -------------------------------------------------------------
INSERT INTO `system_menu` (`id`,`name`,`permission`,`type`,`sort`,`parent_id`,`path`,`icon`,`component`,`component_name`,`status`,`visible`,`keep_alive`,`always_show`,`creator`,`create_time`,`updater`,`update_time`,`deleted`) VALUES
(30100,'教育管理','',1,90,0,'/edu','ep:reading',NULL,NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0')
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`path`=VALUES(`path`),`icon`=VALUES(`icon`),`sort`=VALUES(`sort`),`deleted`=b'0';

-- -------------------------------------------------------------
-- 二级菜单（15 个可见）
-- -------------------------------------------------------------
INSERT INTO `system_menu` (`id`,`name`,`permission`,`type`,`sort`,`parent_id`,`path`,`icon`,`component`,`component_name`,`status`,`visible`,`keep_alive`,`always_show`,`creator`,`create_time`,`updater`,`update_time`,`deleted`) VALUES
(30101,'工作台','edu:stat:query',2,1,30100,'dashboard','ep:data-line','edu/dashboard/index','EduDashboard',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30102,'学员管理','edu:student:query',2,2,30100,'student','ep:user','edu/student/index','EduStudent',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30113,'数据字典','edu:dict:query',2,16,30100,'dict','ep:book','edu/dict/index','EduDict',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30120,'跟进记录','edu:follow-up:query',2,3,30100,'follow-up','ep:chat-dot-round','edu/follow-up/index','EduFollowUp',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30130,'试听管理','edu:trial:query',2,4,30100,'trial','ep:headset','edu/trial/index','EduTrial',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30140,'老师管理','edu:teacher:query',2,5,30100,'teacher','ep:avatar','edu/teacher/index','EduTeacher',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30150,'课程管理','edu:course:query',2,6,30100,'course','ep:notebook','edu/course/index','EduCourse',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30160,'班级管理','edu:class:query',2,7,30100,'class','ep:collection','edu/class/index','EduClass',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30170,'排课管理','edu:lesson:query',2,8,30100,'lesson','ep:calendar','edu/lesson/index','EduLesson',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30180,'点名管理','edu:attendance:query',2,9,30100,'attendance','ep:checked','edu/attendance/index','EduAttendance',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30190,'课时账户','edu:account:query',2,10,30100,'account','ep:wallet','edu/account/index','EduAccount',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30200,'订单管理','edu:order:query',2,11,30100,'order','ep:document','edu/order/index','EduOrder',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30210,'收款管理','edu:payment:query',2,12,30100,'payment','ep:money','edu/payment/index','EduPayment',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30220,'退费管理','edu:refund:query',2,13,30100,'refund','ep:refresh-left','edu/refund/index','EduRefund',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30230,'课时对账','edu:reconcile:query',2,14,30100,'reconcile','ep:files','edu/reconcile/index','EduReconcile',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30240,'教育配置','edu:config:query',2,15,30100,'config','ep:setting','edu/config/index','EduConfig',0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0')
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`permission`=VALUES(`permission`),`type`=VALUES(`type`),`sort`=VALUES(`sort`),`parent_id`=VALUES(`parent_id`),`path`=VALUES(`path`),`icon`=VALUES(`icon`),`component`=VALUES(`component`),`component_name`=VALUES(`component_name`),`visible`=VALUES(`visible`),`deleted`=b'0';

-- -------------------------------------------------------------
-- 三级按钮权限（type=3）
-- -------------------------------------------------------------
INSERT INTO `system_menu` (`id`,`name`,`permission`,`type`,`sort`,`parent_id`,`path`,`icon`,`component`,`component_name`,`status`,`visible`,`keep_alive`,`always_show`,`creator`,`create_time`,`updater`,`update_time`,`deleted`) VALUES
-- 学员
(30103,'学员新增','edu:student:create',3,1,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30104,'学员编辑','edu:student:update',3,2,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30105,'学员删除','edu:student:delete',3,3,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30106,'学员导出','edu:student:export',3,4,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30107,'学员导入','edu:student:import',3,5,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30108,'学员分配','edu:student:assign',3,6,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30109,'学员敏感信息','edu:student:sensitive',3,7,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30110,'公有池查看','edu:student:pool:query',3,8,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30111,'领取学员','edu:student:claim',3,9,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30112,'修改学员状态','edu:student:status',3,10,30102,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 跟进
(30114,'字典维护','edu:dict:update',3,1,30113,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30121,'跟进新增','edu:follow-up:create',3,1,30120,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30122,'跟进编辑','edu:follow-up:update',3,2,30120,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30123,'跟进删除','edu:follow-up:delete',3,3,30120,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 试听
(30131,'试听新增','edu:trial:create',3,1,30130,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30132,'试听编辑','edu:trial:update',3,2,30130,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30133,'试听删除','edu:trial:delete',3,3,30130,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 老师
(30141,'老师新增','edu:teacher:create',3,1,30140,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30142,'老师编辑','edu:teacher:update',3,2,30140,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30143,'老师删除','edu:teacher:delete',3,3,30140,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30144,'老师敏感信息','edu:teacher:sensitive',3,4,30140,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 课程
(30151,'课程新增','edu:course:create',3,1,30150,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30152,'课程编辑','edu:course:update',3,2,30150,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30153,'课程删除','edu:course:delete',3,3,30150,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 班级
(30161,'班级新增','edu:class:create',3,1,30160,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30162,'班级编辑','edu:class:update',3,2,30160,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30163,'班级删除','edu:class:delete',3,3,30160,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 排课
(30171,'排课新增','edu:lesson:create',3,1,30170,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30172,'排课编辑','edu:lesson:update',3,2,30170,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30173,'排课删除','edu:lesson:delete',3,3,30170,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 点名
(30181,'点名操作','edu:attendance:check',3,1,30180,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30182,'改点名状态','edu:attendance:update',3,2,30180,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30183,'撤销点名','edu:attendance:revoke',3,3,30180,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 课时账户
(30191,'手工调整课时','edu:account:adjust',3,1,30190,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30192,'冻结解冻','edu:account:freeze',3,2,30190,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 订单
(30201,'订单新增','edu:order:create',3,1,30200,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30202,'订单编辑','edu:order:update',3,2,30200,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30203,'订单删除','edu:order:delete',3,3,30200,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30204,'订单导出','edu:order:export',3,4,30200,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30205,'订单对内备注','edu:order:internal',3,5,30200,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30206,'订单附件','edu:order:attachment',3,6,30200,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 收款
(30211,'收款登记','edu:payment:create',3,1,30210,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 退费
(30221,'退费申请','edu:refund:create',3,1,30220,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30222,'退费确认','edu:refund:confirm',3,2,30220,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30223,'退费撤销','edu:refund:cancel',3,3,30220,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 对账
(30231,'生成对账','edu:reconcile:generate',3,1,30230,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30232,'确认对账','edu:reconcile:confirm',3,2,30230,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30233,'锁定对账','edu:reconcile:lock',3,3,30230,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30234,'导出对账','edu:reconcile:export',3,4,30230,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
-- 配置
(30241,'保存配置','edu:config:update',3,1,30240,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0'),
(30242,'手动过期','edu:config:expire',3,2,30240,'','','',NULL,0,b'1',b'1',b'1','admin',NOW(),'admin',NOW(),b'0')
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`permission`=VALUES(`permission`),`type`=VALUES(`type`),`sort`=VALUES(`sort`),`parent_id`=VALUES(`parent_id`),`deleted`=b'0';

-- -------------------------------------------------------------
-- 隐藏路由（visible=0，不进菜单栏但可跳转）
-- 设计为独立顶级路由：parent_id=0、visible=0，不挂在 /edu 下，
-- 避免侧边栏出现空白分组。
-- -------------------------------------------------------------
INSERT INTO `system_menu` (`id`,`name`,`permission`,`type`,`sort`,`parent_id`,`path`,`icon`,`component`,`component_name`,`status`,`visible`,`keep_alive`,`always_show`,`creator`,`create_time`,`updater`,`update_time`,`deleted`) VALUES
(30290,'学员详情','edu:student:query',2,90,0,'/edu/student/detail/:id','','edu/student/detail','EduStudentDetail',0,b'0',b'0',b'0','admin',NOW(),'admin',NOW(),b'0'),
(30291,'订单开单','edu:order:create',2,91,0,'/edu/order/create','','edu/order/create','EduOrderCreate',0,b'0',b'0',b'0','admin',NOW(),'admin',NOW(),b'0'),
(30292,'订单详情','edu:order:query',2,92,0,'/edu/order/detail/:id','','edu/order/detail','EduOrderDetail',0,b'0',b'0',b'0','admin',NOW(),'admin',NOW(),b'0'),
(30293,'点名页','edu:attendance:check',2,93,0,'/edu/attendance/check/:lessonId','','edu/attendance/check','EduAttendanceCheck',0,b'0',b'0',b'0','admin',NOW(),'admin',NOW(),b'0'),
(30294,'对账详情','edu:reconcile:query',2,94,0,'/edu/reconcile/detail/:period','','edu/reconcile/detail','EduReconcileDetail',0,b'0',b'0',b'0','admin',NOW(),'admin',NOW(),b'0')
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`permission`=VALUES(`permission`),`path`=VALUES(`path`),`component`=VALUES(`component`),`component_name`=VALUES(`component_name`),`visible`=b'0',`deleted`=b'0';

-- =============================================================
-- 校验：执行后应为 1 个目录 + 21 个菜单（16 可见 + 5 隐藏）+ 51 个按钮
-- =============================================================
-- SELECT type, COUNT(*) FROM system_menu WHERE id BETWEEN 30100 AND 30299 AND deleted = b'0' GROUP BY type;
-- 期望：type=1 -> 1；type=2 -> 21；type=3 -> 51
