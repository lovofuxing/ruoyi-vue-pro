# MIGRATION-NOTES · 本轮模型变更落到哪里

本轮依据《需求重梳任务书 v4》（2026-11-30，Mika 下发，Jonny 拍板）与 Mika 2026-11-30《班级与分班 · 重构方案》+《私教课三项已定》。旧目录 `docs/architecture/ALTA-11-education-saas/`（17 篇 Markdown + 4 个 SQL）整体作废，改为本目录的模块化结构。旧目录在基线分支 `master-jdk25` 上本来就不存在（它只存在于 `docs/alta-11-design` 分支），因此本 PR 不产生删除记录，历史版本见分支 `docs/alta-11-design` 与已关闭的 PR #1。

## 1. M1–M21 落点

| # | 变更 | 落点 | 影响 |
|---|---|---|---|
| M1 | 删除自建 `edu_dict_type` / `edu_dict_data`，展示型枚举改挂全局 `system_dict_*` | `cross/sql/V2__edu_dict_seed.sql`；`11-setting/prd.md` §9 第 4/5 行改为「M1 后取消」；`cross/07-decisions.md` D-15 | 字典种子 8 类型 54 项写全局表，id 段 700–707 / 3200–3253 |
| M2 | 新增 `edu_course_price`（课程标准收费） | `03-course/design.md` §1 `TBL-06`；`03-course/prd.md` §4；`03-course/sql/ddl.sql`；接口 `API-044`–`API-047`；错误码 `COURSE_PRICE_NOT_EXISTS` / `COURSE_PRICE_REFERENCED` | 新增 1 张表、4 个接口、2 条错误码 |
| M3 | `edu_teacher.user_id` NOT NULL + `UNIQUE(tenant_id, user_id)`；建老师=建系统用户；允许兼教务 | `07-teacher/design.md` §1 `TBL-14`；`07-teacher/prd.md` §4；错误码 `TEACHER_USER_DUPLICATE`；`cross/07-decisions.md` D-18 | 老师表 1 列改非空、1 个普通索引升唯一索引 |
| M4 | `class_type` 语义改为 1 一对一 / 2 一对多 | `03-course/design.md` `TBL-05`；`04-class/design.md` `TBL-07`；`cross/sql/V2__edu_dict_seed.sql` 不含班型（逻辑型，M9） | 字段名不变，注释与前端选项改 |
| M5 | 课时账户粒度改 `(student_id, course_id, teacher_id)` 唯一（班课 `teacher_id=0`），报名=一条入账批次 | `09-account/design.md` `TBL-19` / `TBL-20`；`09-account/prd.md` §4；`API-103`–`API-111`；`cross/07-decisions.md` D-16 | `edu_student_course` 重写，新增 `edu_account_batch`；余额 = 批次剩余之和 |
| M6 | 扣课顺序链简化：账户内先到期 → 再入账先后，赠课是否最后扣为配置 | `09-account/design.md` §1 与 §4；`cross/07-decisions.md` D-04；`11-setting/prd.md` §3 配置 `account.deduct.order` / `account.gift.deduct-last` | 配置 2 项语义不变，判定链由三级降为两级 |
| M7 | `sale_mode`（1 课时包 / 2 周期班 / 3 一对一）互斥，同一账户内形态一致 | `03-course/design.md` `TBL-05`；`08-order/design.md` `TBL-15`/`TBL-16`；错误码 `COURSE_SALE_MODE_MISMATCH`；`08-order/prd.md` §6 `AC-08-*` | 课程与订单明细各加 1 列，新增 1 条错误码 |
| M8 | 五中心菜单重构，菜单种子与权限点全部重排 | `cross/03-menu.md`；`cross/02-permissions.md`；`cross/sql/V1__edu_menu_seed.sql`（82 行） | 5 个一级模块 + 首页；权限点 71 个 |
| M9 | 枚举分两类：展示型进 `system_dict_*`，逻辑型用 Java 枚举 | `cross/sql/V2__edu_dict_seed.sql`（8 类 54 项）；各模块 `design.md` 状态机用常量 | 不建 `edu_dict_*`，逻辑状态不占字典 |
| M10 | 学员编号已定（Jonny 2026-11-30）：不设业务编号，删除 `edu_student.student_no` 与 `uk_tenant_student_no`，删除配置项 `student.no.rule` | `02-student/prd.md` §3 `FR-02-01` 与 `design.md` §5；`cross/07-decisions.md` D-19；`cross/09-open-questions.md` `OP-01`（已关闭） | 学员表少 1 列 1 索引；租户配置 17 项 |
| M11 | 分班与订单解耦：`edu_class_student` 保留 `consume_course_id`（默认值）与 `reason`；班级不再决定扣课 | `04-class/prd.md` §8 与 `design.md` §4；`cross/07-decisions.md` D-21 | 不校验订单、不要求先买后分 |
| M12 | 私教课六问定案：允许 1v2/1v3、按老师级别定价、不进班级、按课次 `dec_count` 扣 | `12-tutoring/prd.md` §9；`cross/07-decisions.md` D-27；`03-course` 价目 `teacher_level`；`09-account` 账户含 `teacher_id` | `edu_course` 加 `max_students`/`dec_lessons`，价目加 `teacher_level` |
| M13 | 排课分层：班级 → 排课计划 → 时段规则 → 课次，一次生成整期课次 | `05-schedule/prd.md` §2/§3；`design.md` `TBL-09`/`TBL-10`/`TBL-11`；`API-069`–`API-074`；`cross/07-decisions.md` D-25 | 新增 2 张表（`edu_schedule_plan` / `edu_schedule_rule`）、6 个接口 |
| M15 | 班级教学参数 8 项（扣减课时、授课课时、单次时长、开课人数、请假扣课模式、未到扣课、在线选班、可超额）+ 删除计划起止日期 | `04-class/design.md` `TBL-07`；`04-class/prd.md` §3 `FR-04-09`；`cross/07-decisions.md` D-29 | 班级表加 8 列、删 2 列 |
| M16 | Stage 3 参考系统调研结论：新增 `OP-07`–`OP-09`、`12-tutoring` 增加「与参考系统的差异及理由」 | `cross/09-open-questions.md`；`12-tutoring/prd.md` §10 | 不改模型，只登记待决与差异说明 |
| M14 | 点名并入课次学员：`edu_lesson_student` 承载名单/签到/实扣/消费课程；支持补课生与一课多师 | `06-attendance/prd.md` 与 `design.md` `TBL-12`/`TBL-13`；`API-075`–`API-081`；`cross/07-decisions.md` D-26 | 删 `edu_attendance`，新增 2 张表（`edu_lesson_student` / `edu_lesson_teacher`）；扣课唯一键改挂 `lesson_student_id` |
| M17 | 一个班可挂多门课（Jonny 2026-12-01 裁决 `OP-07`）：新增班级-课程关联表 `edu_class_course`；`edu_class.course_id` 降为主课程 | `04-class/design.md` `TBL-26`；`04-class/prd.md` `FR-04-10` / `AC-04-11`；`API-058` / `API-059`；`cross/07-decisions.md` D-30；错误码 `CLASS_COURSE_DUPLICATE` / `CLASS_COURSE_NOT_EXISTS` | 新增 1 张表、2 个接口、2 条错误码；分班仍按 `edu_class_student.consume_course_id`，扣课仍按 `lesson_student.consume_course_id` |
| M18 | 约课 / 在线选班纳入首发（`OP-08`，D-31）+ 排课保存即校验、冲突二次确认（`OP-09`，D-32） | 新模块 `14-reservation/`（`TBL-27`，`API-137`–`API-142`）；`05-schedule/prd.md` `FR-05-11` / `AC-05-11`；`edu_lesson.conflict_flag` / `conflict_detail`；`cross/07-decisions.md` D-31 / D-32；错误码 `LESSON_CONFLICT_UNCONFIRMED` 与约课 5 条 | 新增约课菜单 1 个、错误码 7 条；`OP-02` 关闭 |
| M19 | 约课首发只做机构侧、家长端预留（`OP-10`，D-33）：预约单加 `channel` 与 `operator_type`；删除自助约课接口与 `edu:reservation:self`；`/edu/app-api/reservation/*` 只留契约占位；`edu_class.allow_online_select` 语义改为「该班是否允许被约/被选」 | `14-reservation/design.md` §5「家长端接入预留」；`14-reservation/sql/ddl.sql`；`14-reservation/prd.md` `FR-14-04` / `AC-14-04`；`cross/07-decisions.md` D-33；`cross/09-open-questions.md` `OP-10`（已关闭）；`cross/06-acceptance.md` 真实场景第 4 步 | 入口与权限点各删 1（自助约课）、租户配置 20 → 19；不新建表、不改管理端接口契约 |
| M20 | 班级约课与私教约课拆成两个模块（Mika 2026-12-01 定案，D-34）：`14-reservation` 只做班级约课，`edu_teacher_available` 迁到 `12-tutoring` 并加上座上限 `max_students`；`edu_reservation` 用 `biz_type` 分流 | `14-reservation/*`（`TBL-27`）；`12-tutoring/*`（`TBL-28`，`API-130`–`API-132`）；`cross/07-decisions.md` D-34；`cross/02-permissions.md` `edu:tutoring:*`；`cross/03-menu.md` 教务中心两个约课菜单 | 新增 1 个页面菜单与 1 个按钮权限点、3 个接口、错误码 1 条 |
| M21 | 约课挂课次、不设约课计划表（`OP-11` 关闭，D-35）+ 约课配置三层与人数不满三档（D-36）：删除 `edu_reservation_plan`；`edu_lesson` 加 `open_reserve` / `reserve_capacity` / `max_per_student` / `min_students`；`edu_lesson_student` 加 `join_reason`；预约单 `target_id` 指向课次或档期、加 `approve_time` 与 `5 待审核`；新增 `API-071`/`API-072`（课次开放设置）与 `API-138`（审核） | `14-reservation/*`（`TBL-27`、`API-137`–`API-142`）；`05-schedule/*`（`TBL-09` 三列、`FR-05-12`）；`06-attendance/sql/ddl.sql`（`join_reason`）；`12-tutoring/*`（`TBL-28`、`FR-12-05`/`FR-12-08`）；`11-setting/prd.md` §10（28 项 10 组）；`cross/07-decisions.md` D-35/D-36；`cross/09-open-questions.md` `OP-12` | 表 29 → 28、接口 146 → 142、权限点 76 不变（删 `edu:reservation:publish`、加 `edu:reservation:approve`）、配置 19 → 28（9 组 → 10 组）、决策 34 → 36、待决 11 → 12、错误码 69 → 68 |

| M22 | 取消班级主课程、班级课程集合即排课范围（ALTA-20，D-37）+ 转班独立接口且只能同课程（D-38）：删 `edu_class.course_id` 与 `idx_tenant_course`；删 `edu_class_course.is_primary`；课程随 `API-048` / `API-049` 用 `courseIds` + `courses` 同事务提交；`API-059 /update-courses` 作废（编号留空不复用）；新增 `API-079 /transfer-student` 与错误码 `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007；排课 `course_id` 必须落在班级课程集合内 | `04-class/design.md` `TBL-07` / `TBL-26` / §2.1–§2.2；`04-class/prd.md` `FR-04-01` / `FR-04-02` / `FR-04-10`、`AC-04-01`–`AC-04-14`；`04-class/sql/ddl.sql`；`04-class/flows/*`；`05-schedule/design.md` §4–§5、`prd.md` `FR-05-01` / `AC-05-13`；`cross/04-errors.md`、`cross/06-acceptance.md`、`cross/07-decisions.md` D-37 / D-38（**覆盖 M17 的「`edu_class.course_id` 降为主课程」口径**） | 删 1 列 + 1 个普通索引 + 1 列；接口总数不变（作废 1 个、新增 1 个）；权限点 4 个不变（`API-079` 复用 `edu:class:update`）；错误码 +1；决策 +2 |
| M23 | 班级详情补四块：排课信息 / 班级课表 / 上课记录 / 课后作业（ALTA-21，D-39–D-46）：班级详情从 900px 弹窗改独立路由页（复用隐藏菜单 `30191`，覆盖 `D-11` 对该页的适用）；新增模块 `15-homework/`（`TBL-30`，`API-147`–`API-152`，权限点 `PERM-079`–`PERM-080`，菜单 `30143` / `30257`，错误码 2 条，任务 `eduHomeworkAutoCloseJob`）；新增 `API-146` 班级上课记录（权限复用 `edu:attendance:query`）；`API-065` / `API-077` 加可选 `classId` 并补聚合出参 | `docs/architecture/ALTA-21-class-detail/README.md`；`15-homework/*`；`04-class/design.md`（API-146 行、详情页形态段）；`04-class/ui/班级管理-详情页.md`、`04-class/ui/README.md`；`05-schedule/design.md` §2.1；`06-attendance/design.md` §2.1；`cross/02-permissions.md`、`03-menu.md`、`04-errors.md`、`07-decisions.md`（D-39–D-46，覆盖 D-11）、`08-risks.md`（RISK-16–RISK-18）、`README.md`、`sql/V1__edu_menu_seed.sql`（89 → 91 行） | 新增 1 张表、7 个接口、2 个权限点、2 行菜单种子、2 条错误码、8 条决策、3 条风险；配置项 0 新增（`yudao.edu.*` 11 项、`edu_tenant_config` 28 项不变）；`API-059` 保持作废，`API-079` 双占用登记为 RISK-16 |
| M24 | 班级详情「排课信息」页签补课次段：可改可删，已点名拦截（ALTA-21 追加，D-47 / D-48）：课次列表复用 `API-064`（`EduLessonPageReqVO` 加可选 `classId` / `lessonDateFrom` / `lessonDateTo`，`EduLessonRespVO` 加 `expectedCount` / `capacity` / `reservedCount`）；修改复用 `API-061`（只改时间/老师/教室时走 `API-068`）；删除复用 `API-062`，批量删除由前端逐条调用（单次 ≤100 条）；名单复用 06 `API-079`；`API-061` / `API-062` / `API-068` 只在设计稿补错误码列，不改语义；新增 `OP-14` 已点名课次的撤销与改判 | `docs/architecture/ALTA-21-class-detail/README.md`（§0.3、§1.2、§2.9、§2.11、§3.2、§5.3、§8.2、§9.3、§10 D-47/D-48、§11 RISK-19、§12.4、§14）；`04-class/design.md`、`04-class/prd.md`（FR-04-13、AC-04-20–22）、`04-class/ui/班级管理-详情页.md` §3/§4.3；`05-schedule/design.md` §2.1–§2.2、API-061/062/068 错误码列；`cross/07-decisions.md`、`08-risks.md`、`09-open-questions.md`、`README.md` | 接口 0 新增、权限点 0 新增、菜单行 0 新增、错误码 0 新增（复用 `LESSON_HAS_ATTENDANCE` 1_003_006_003 与 `LESSON_STATUS_INVALID` 1_003_006_004）、表结构 0 改动；决策 +2（46 → 48）、风险 +1（18 → 19）、待决项 +1（13 → 14） |
| M26 | 课后作业与班级解耦（ALTA-21 终裁，D-52）：删 `edu_homework.class_id` 与 `idx_tenant_class_publish`；新增 `TBL-32 edu_homework_target`（`homework_id` / `target_type` 1 班级 2 学员 / `target_id`，唯一键 `uk_tenant_homework_target`、普通索引 `idx_tenant_target`）；一份作业可布置给 1–20 个班级或 1–20 名指定学员（本期不混选）；`API-147` 的 `classId` 语义改为「布置对象包含该班级」（`EXISTS` 子查询）；`API-148` 出参删 `classId` / `className` / `classStatus`、加 `targets` / `targetSummary`；`API-149` / `API-150` 的 `classId` 换成 `targets`，同事务写两表，修改按差量对齐覆盖；`API-151` 发布展开改为「班级目标取在读 + 指定学员取本人，`UNION` 去重」；`lessonId` 必须属于某个班级目标，无班级目标时必须为空 | `docs/architecture/ALTA-21-class-detail/README.md`；`15-homework/{README.md,prd.md,design.md,sql/ddl.sql,ui/布置作业弹窗.md,ui/课后作业-列表.md}`；`04-class/prd.md`（FR-04-16）、`04-class/ui/班级管理-详情页.md` §4.6；`cross/07-decisions.md`（D-52）、`08-risks.md`（RISK-21）、`06-acceptance.md`（AC-15-15–17）、`README.md` | 表 31 → 32（删 1 列 + 1 索引、加 1 表）；接口 0 新增、权限点 0 新增、菜单 0 新增、错误码 0 新增（复用 `STUDENT_NOT_EXISTS` 1_003_001_000）；决策 51 → 52、风险 20 → 21、AC 135 → 138 |
| M25 | 课后作业恢复老师登记与批改（ALTA-21 追加，D-49 / D-50 / D-51）：恢复 `TBL-31 edu_homework_record`（`homework_id` / `student_id` / `status` 0 未交 1 已交 2 已批改 / `submit_time` / `score` / `remark`，唯一键 `uk_tenant_homework_student`，索引 `idx_tenant_student`）；新增 `API-153` 记录分页（`edu:homework:query`）与 `API-154` 记录批量保存（`edu:homework:record`，单次 1–100 项）；发布时按班级在册学员批量生成记录行（快照语义，幂等补齐）；`API-147` 出参扩为 `EduHomeworkPageRespVO{list, total, summary}` 并新增 `expectedCount` / `submittedCount` / `gradedCount` 三列；新增权限点 `PERM-081`（按钮 `30258`）给校长/教务/老师；错误码新增 `HOMEWORK_RECORD_NOT_EXISTS` 1_003_015_002 | `docs/architecture/ALTA-21-class-detail/README.md`（§0.3、§2.2、§2.8、§2.9、§2.10–§2.13 重编号、§3.2、§3.3、§4.2、§4.4、§5.1–§5.5、§6.2、§6.3、§7.3、§8.1、§10 D-49–D-51、§11 RISK-20、§12.7、§13、§14、§15）；`15-homework/{README.md,prd.md,design.md,sql/ddl.sql,ui/课后作业-列表.md}`；`04-class/prd.md`（FR-04-16、AC-04-19）、`04-class/ui/班级管理-详情页.md` §3/§4.6；`cross/02-permissions.md`、`03-menu.md`、`04-errors.md`、`06-acceptance.md`（AC-15-11–13）、`07-decisions.md`、`08-risks.md`、`09-open-questions.md`（OP-13 改写）、`README.md`、`sql/V1__edu_menu_seed.sql`（91 → 92 行） | 新增 1 张表、2 个接口、1 个权限点、1 行菜单种子、1 条错误码、3 条决策（48 → 51）、1 条风险（19 → 20）；`PERM-081` 由「留空不复用」恢复使用；`D-40` 的「只做布置侧」部分由 D-49 覆盖；配置项 0 新增 |

## 2. 目录处置

| 旧 | 新 |
|---|---|
| `docs/architecture/ALTA-11-education-saas/requirements/01–06` | 各模块 `prd.md` + `cross/06-acceptance.md`（逐篇映射见 `README.md` §5） |
| `docs/architecture/ALTA-11-education-saas/design/01–11` | 各模块 `design.md` + `cross/` 总表 |
| `docs/architecture/ALTA-11-education-saas/design/sql/V1–V4` | `cross/sql/V1–V3` + 各模块 `sql/ddl.sql` |

旧目录未在新分支保留。理由：基线分支 `master-jdk25` 没有 `docs/`，保留旧文件等于把作废口径带进新结构；需要对照时切 `docs/alta-11-design` 分支。

## 3. 新增 `13-data/` 的说明

任务书列了 12 个模块目录，没有给「数据中心」单独目录，但菜单方案包含一级模块「数据中心」与 2 个二级菜单（经营汇总 / 财务数据）。为了不让菜单没有文档归属，新增 `13-data/`，只放 4 个统计接口（`API-133`–`API-136`）与 2 个页面权限点，不新增表。

## 4. 编号与规模变化

| 项 | 旧（`docs/alta-11-design`） | 新（本目录） | 原因 |
|---|---|---|---|
| 数据表 | 22 | 28 | −1 `edu_attendance` +4 排课与课次学员 +1 `edu_class_course` +3 约课表 |
| 接口 | 127 | 142 | 删字典 8 + 加收费标准 4 + 排课计划 6 + 多课程班 2 + 课次开放设置 2 + 班级约课 6 + 私教约课 3（另有 1 个家长端契约占位未实现，不计入编号；删约课计划 7） |
| 权限点 | 67 | 76 | 删字典 2 + 账户导出/解冻 2 + 排课计划 4 + 约课 3 + 私教约课 2（删 `edu:reservation:publish`、加 `edu:reservation:approve`） |
| 菜单行 | 73 | 87 | 5 目录 + 首页 + 20 页面 + 5 隐藏 + 54 按钮 + 约课管理与私教约课 2 页 |
| 错误码 | 55 | 68 | 删字典 4 + 新增 25（编号/价目/形态/批次/老师账号/班级状态/排课计划/课次学员/多课程班/排课冲突/约课/私教可约时段） |
| 租户配置 | 18 | 28 | 删除 `student.no.rule`，新增约课 2 项（`reservation.max-advance-days` / `reservation.cancel-before-hours`）；私教约课不新增配置 |
| 决策 | 18 | 36 | 新增 D-15 至 D-34（字典、账户粒度、形态互斥、老师账号、编号、菜单、分班、私教、枚举、路由前缀、排课分层、点名并入、私教形态、主班、多课程班、约课纳首发、排课冲突软拦截、约课首发范围、两类约课划分、约课挂课次、约课配置三层） |

## 5. 本轮不做

- 不写 `src/`、不建表、不执行任何 SQL。
- 不实现租户开通初始化（只在 `11-setting/prd.md` §9 登记清单）。
- 不做页面级交互与字段级校验（下一轮逐模块细化）。
- 不改套餐、不改 `TenantPackageServiceImpl`、不改 `sql/mysql/ruoyi-vue-pro.sql`。
- `OP-05`（`/dashboard` 与上游路由冲突核对）未拍板前不进拆票。
- `OP-01`–`OP-04`、`OP-06`–`OP-10` 已关闭，条目保留只为编号连续。
