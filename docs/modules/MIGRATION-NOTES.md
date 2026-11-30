# MIGRATION-NOTES · 本轮模型变更落到哪里

本轮依据《需求重梳任务书 v4》（2026-11-30，Mika 下发，Jonny 拍板）与 Mika 2026-11-30《班级与分班 · 重构方案》+《私教课三项已定》。旧目录 `docs/architecture/ALTA-11-education-saas/`（17 篇 Markdown + 4 个 SQL）整体作废，改为本目录的模块化结构。旧目录在基线分支 `master-jdk25` 上本来就不存在（它只存在于 `docs/alta-11-design` 分支），因此本 PR 不产生删除记录，历史版本见分支 `docs/alta-11-design` 与已关闭的 PR #1。

## 1. M1–M14 落点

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

## 2. 目录处置

| 旧 | 新 |
|---|---|
| `docs/architecture/ALTA-11-education-saas/requirements/01–06` | 各模块 `prd.md` + `cross/06-acceptance.md`（逐篇映射见 `README.md` §5） |
| `docs/architecture/ALTA-11-education-saas/design/01–11` | 各模块 `design.md` + `cross/` 总表 |
| `docs/architecture/ALTA-11-education-saas/design/sql/V1–V4` | `cross/sql/V1–V3` + 各模块 `sql/ddl.sql` |

旧目录未在新分支保留。理由：基线分支 `master-jdk25` 没有 `docs/`，保留旧文件等于把作废口径带进新结构；需要对照时切 `docs/alta-11-design` 分支。

## 3. 新增 `13-data/` 的说明

任务书列了 12 个模块目录，没有给「数据中心」单独目录，但菜单方案包含一级模块「数据中心」与 2 个二级菜单（经营汇总 / 财务数据）。为了不让菜单没有文档归属，新增 `13-data/`，只放 4 个统计接口（`API-126`–`API-129`）与 2 个页面权限点，不新增表。

## 4. 编号与规模变化

| 项 | 旧（`docs/alta-11-design`） | 新（本目录） | 原因 |
|---|---|---|---|
| 数据表 | 22 | 25 | −1 `edu_attendance` +4 `edu_schedule_plan` / `edu_schedule_rule` / `edu_lesson_student` / `edu_lesson_teacher` |
| 接口 | 127 | 129 | 删字典 8 + 加收费标准 4 + 加排课计划 6 |
| 权限点 | 67 | 71 | 删字典 2 + 账户导出/解冻 2 + 排课计划 4 |
| 菜单行 | 73 | 82 | 5 目录 + 首页 + 19 页面 + 5 隐藏 + 52 按钮 |
| 错误码 | 55 | 62 | 删字典 4 + 新增 11（编号/价目/形态/批次/老师账号/班级状态/排课计划/课次学员） |
| 租户配置 | 18 | 17 | 删除 `student.no.rule`（不再设学员编号） |
| 决策 | 18 | 28 | 新增 D-15 至 D-28（字典、账户粒度、形态互斥、老师账号、编号、菜单、分班、私教、枚举、路由前缀、排课分层、点名并入、私教形态、主班） |

## 5. 本轮不做

- 不写 `src/`、不建表、不执行任何 SQL。
- 不实现租户开通初始化（只在 `11-setting/prd.md` §9 登记清单）。
- 不做页面级交互与字段级校验（下一轮逐模块细化）。
- 不改套餐、不改 `TenantPackageServiceImpl`、不改 `sql/mysql/ruoyi-vue-pro.sql`。
- `OP-02` / `OP-05` / `OP-07` / `OP-08` / `OP-09` 未拍板前不进拆票；`OP-01` / `OP-03` / `OP-04` / `OP-06` 已关闭，条目保留只为编号连续。
