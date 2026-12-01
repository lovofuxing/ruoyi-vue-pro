# 05 排课与课次 · 功能流程图（flows）

> 本目录只新增文档：不改 `prd.md` / `design.md` / `sql/`，不改 `src/`，不建表、不执行 SQL。
> 覆盖口径：索引表 A 的行数 = 本模块权限点数 = **9**（`../cross/02-permissions.md`：PERM-008、PERM-011 菜单 + PERM-045 / PERM-046 / PERM-047 / PERM-051 / PERM-055 / PERM-056 / PERM-057 按钮）。
> 编号：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`；与本模块 `design.md`、`../cross/` 总表一一对应。

## 1. 索引表 A：按钮 → 权限点（分母 9，逐行覆盖）

| # | 按钮 | 所在页面 | 权限点 | 对应 FR | 图文件 | 涉及表 | 涉及接口 |
|---|---|---|---|---|---|---|---|
| 1 | 进入「排课管理」、课表按周/月查询、查看课次详情 | 排课管理 `/academic/lesson` | `edu:lesson:query`（PERM-008） | FR-05-01 | [FR-05-00-课表与课次查询.md](FR-05-00-课表与课次查询.md) | TBL-09 | API-063、API-064、API-065 |
| 2 | 进入「排课计划」、计划列表与详情 | 排课计划 `/academic/schedule-plan` | `edu:schedule:query`（PERM-011） | FR-05-04 | [FR-05-00-课表与课次查询.md](FR-05-00-课表与课次查询.md) | TBL-10、TBL-11 | API-076、API-077 |
| 3 | 新增课次（含批量新建） | 排课管理 → 右上「新增课次」/「批量新建」 | `edu:lesson:create`（PERM-045） | FR-05-01、FR-05-02、FR-05-03、FR-05-11 | [FR-05-01-手工新增课次.md](FR-05-01-手工新增课次.md) | TBL-09 | API-060、API-066、API-069 |
| 4 | 删除课次 | 排课管理 → 行内「删除」 | `edu:lesson:delete`（PERM-046） | FR-05-13（PRD 缺该 FR，见 §8） | [FR-05-13-删除课次与排课计划.md](FR-05-13-删除课次与排课计划.md) | TBL-09 | API-062 |
| 5 | 调课、停课、复课、取消课次、修改课次 | 排课管理 → 行内「调课」「停课」「取消」 | `edu:lesson:update`（PERM-047） | FR-05-05、FR-05-06 | [FR-05-05-调课.md](FR-05-05-调课.md)、[FR-05-06-停课与复课.md](FR-05-06-停课与复课.md) | TBL-09 | API-061、API-067、API-068 |
| 6 | 开放约课设置 | 排课管理 → 行内「开放约课」 | `edu:reservation:update`（PERM-051） | FR-05-12 | [FR-05-12-课次开放约课设置.md](FR-05-12-课次开放约课设置.md) | TBL-09 | API-071、API-072 |
| 7 | 新增排课计划（含时段规则） | 排课计划 → 右上「新增」 | `edu:schedule:create`（PERM-055） | FR-05-04 | [FR-05-04-排课计划.md](FR-05-04-排课计划.md) | TBL-10、TBL-11 | API-073 |
| 8 | 删除排课计划 | 排课计划 → 行内「删除」 | `edu:schedule:delete`（PERM-056） | FR-05-13（PRD 缺该 FR，见 §8） | [FR-05-13-删除课次与排课计划.md](FR-05-13-删除课次与排课计划.md) | TBL-10 | API-075 |
| 9 | 修改排课计划、生成课次 | 排课计划 → 行内「修改」「生成课次」 | `edu:schedule:update`（PERM-057） | FR-05-04、FR-05-10、FR-05-11 | [FR-05-04-排课计划.md](FR-05-04-排课计划.md)、[FR-05-10-生成课次.md](FR-05-10-生成课次.md) | TBL-10、TBL-11、TBL-09 | API-074、API-078 |

索引表 A 行数 = 9 = 权限点数 9（自检命令见 §9）。
补充：`API-071` 的权限点是 `edu:reservation:query`（PERM-012，属 14-reservation 菜单权限），不在本模块 9 个权限点内，出现在 FR-05-12 的图里。

## 2. 索引表 B：流程文件清单（9 篇）

| # | 图文件 | 对应 FR | 主按钮 | 权限点 | 是否有独立权限点 |
|---|---|---|---|---|---|
| 1 | [FR-05-00-课表与课次查询.md](FR-05-00-课表与课次查询.md) | FR-05-01 | 课表 / 计划列表查询 | `edu:lesson:query`、`edu:schedule:query` | 是（PERM-008、PERM-011，菜单级） |
| 2 | [FR-05-01-手工新增课次.md](FR-05-01-手工新增课次.md) | FR-05-01、FR-05-02、FR-05-03、FR-05-11 | 新增课次 | `edu:lesson:create` | 是（PERM-045） |
| 3 | [FR-05-04-排课计划.md](FR-05-04-排课计划.md) | FR-05-04 | 新增 / 修改计划 | `edu:schedule:create`、`edu:schedule:update` | 是（PERM-055、PERM-057） |
| 4 | [FR-05-10-生成课次.md](FR-05-10-生成课次.md) | FR-05-10、FR-05-11 | 生成课次 | `edu:schedule:update` | 否（复用 PERM-057） |
| 5 | [FR-05-05-调课.md](FR-05-05-调课.md) | FR-05-05 | 调课 | `edu:lesson:update` | 是（PERM-047） |
| 6 | [FR-05-06-停课与复课.md](FR-05-06-停课与复课.md) | FR-05-06 | 停课 / 复课 / 取消 | `edu:lesson:update` | 否（复用 PERM-047） |
| 7 | [FR-05-07-今日冲突课次.md](FR-05-07-今日冲突课次.md) | FR-05-07 | 今日冲突（页面区块） | `edu:lesson:query` | 否（复用 PERM-008） |
| 8 | [FR-05-12-课次开放约课设置.md](FR-05-12-课次开放约课设置.md) | FR-05-12 | 开放约课 | `edu:reservation:update`、`edu:reservation:query` | 是（PERM-051；查询用 PERM-012） |
| 9 | [FR-05-13-删除课次与排课计划.md](FR-05-13-删除课次与排课计划.md) | FR-05-13（新增编号） | 删除课次 / 删除计划 | `edu:lesson:delete`、`edu:schedule:delete` | 是（PERM-046、PERM-056） |

FR-05-02 / FR-05-03 / FR-05-11 是「保存即校验」的行为约束、没有独立按钮与接口，落点写在 FR-05-01 与 FR-05-10 两张图里，不单独出图。
抽屉内的次要按钮（返回、取消、重置、导出）并入各自主图，不单独出图。

## 3. 接口契约（本模块全量 19 个）

逐行取自 `design.md` §2；`design.md` 未列的错误码按 `../cross/04-errors.md` 总表补齐，补的那几个在 §8 缺陷清单第 5、6、9、10 条逐条登记。

错误码取值规则：**码值一律以 `../cross/04-errors.md` 为唯一登记处**，一个错误名只对应一个码，不按接口分叉。`design.md` §2 API-072 行把 `LESSON_STATUS_INVALID` 写成 `1_003_006_003`，与总表里 `LESSON_HAS_ATTENDANCE` 的 `1_003_006_003` 撞号；本目录不照抄该行，`LESSON_STATUS_INVALID` 全模块统一取总表的 `1_003_006_004`，并把 `design.md` 这处登记为缺陷第 2 条，待维护人修正。

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 |
|---|---|---|---|---|---|---|
| API-060 | POST | `/admin-api/edu/lesson/create` | `edu:lesson:create` | EduLessonSaveReqVO（含 `confirmConflict`） | EduLessonSaveRespVO | `EDU_PARAM_ERROR` 1_003_000_000；`LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013 |
| API-061 | PUT | `/admin-api/edu/lesson/update` | `edu:lesson:update` | EduLessonSaveReqVO（含 `confirmConflict`） | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013 |
| API-062 | DELETE | `/admin-api/edu/lesson/delete?id=` | `edu:lesson:delete` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000 |
| API-063 | GET | `/admin-api/edu/lesson/get?id=` | `edu:lesson:query` | id: Long | EduLessonRespVO | `LESSON_NOT_EXISTS` 1_003_006_000 |
| API-064 | GET | `/admin-api/edu/lesson/page` | `edu:lesson:query` | EduLessonPageReqVO | PageResult\<EduLessonRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-065 | GET | `/admin-api/edu/lesson/calendar` | `edu:lesson:query` | EduLessonCalendarReqVO | List\<EduLessonCalendarRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-066 | POST | `/admin-api/edu/lesson/batch-create` | `edu:lesson:create` | EduLessonBatchCreateReqVO | EduLessonBatchCreateRespVO | `EDU_PARAM_ERROR` 1_003_000_000；`LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013 |
| API-067 | PUT | `/admin-api/edu/lesson/cancel?id=` | `edu:lesson:update` | id: Long | Boolean | `LESSON_NOT_EXISTS` 1_003_006_000；`LESSON_STATUS_INVALID` 1_003_006_004 |
| API-068 | PUT | `/admin-api/edu/lesson/reschedule` | `edu:lesson:update` | EduLessonRescheduleReqVO | EduLessonSaveRespVO | `LESSON_NOT_EXISTS` 1_003_006_000；`LESSON_HAS_ATTENDANCE` 1_003_006_003 |
| API-069 | POST | `/admin-api/edu/lesson/check-conflict` | `edu:lesson:query` | EduLessonConflictReqVO | EduLessonConflictRespVO | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-070 | GET | `/admin-api/edu/lesson/conflict-today` | `edu:lesson:query` | EduLessonConflictTodayReqVO | List\<EduLessonConflictTodayRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-071 | GET | `/admin-api/edu/lesson/reserve-page` | `edu:reservation:query` | EduLessonReservePageReqVO（classId、dateFrom、dateTo、openReserve） | PageResult\<EduLessonReserveRespVO\> | `CLASS_NOT_EXISTS` 1_003_005_000 |
| API-072 | PUT | `/admin-api/edu/lesson/reserve-setting` | `edu:reservation:update` | EduLessonReserveSettingReqVO（`lessonIds` + `openReserve` / `reserveCapacity` / `maxPerStudent` / `minStudents`） | Integer（更新条数） | `LESSON_NOT_EXISTS` 1_003_006_000；`LESSON_STATUS_INVALID` 1_003_006_004（按总表，`design.md` 行见缺陷第 2 条）；`EDU_PARAM_ERROR` 1_003_000_000；`TENANT_EXPIRED_READONLY` 1_003_000_005 |
| API-073 | POST | `/admin-api/edu/schedule-plan/create` | `edu:schedule:create` | EduSchedulePlanSaveReqVO | Long（新建主键） | `CLASS_NOT_EXISTS` 1_003_005_000；`COURSE_NOT_EXISTS` 1_003_004_000 |
| API-074 | PUT | `/admin-api/edu/schedule-plan/update` | `edu:schedule:update` | EduSchedulePlanSaveReqVO | Boolean | `SCHEDULE_PLAN_NOT_EXISTS` 1_003_006_010 |
| API-075 | DELETE | `/admin-api/edu/schedule-plan/delete?id=` | `edu:schedule:delete` | id: Long | Boolean | `SCHEDULE_PLAN_NOT_EXISTS` 1_003_006_010；`SCHEDULE_PLAN_STATUS_INVALID` 1_003_006_011 |
| API-076 | GET | `/admin-api/edu/schedule-plan/get?id=` | `edu:schedule:query` | id: Long | EduSchedulePlanRespVO | `SCHEDULE_PLAN_NOT_EXISTS` 1_003_006_010 |
| API-077 | GET | `/admin-api/edu/schedule-plan/page` | `edu:schedule:query` | EduSchedulePlanPageReqVO | PageResult\<EduSchedulePlanRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-078 | POST | `/admin-api/edu/schedule-plan/generate?id=` | `edu:schedule:update` | id: Long | EduScheduleGenerateRespVO | `SCHEDULE_PLAN_EMPTY_RULE` 1_003_006_012；`SCHEDULE_PLAN_STATUS_INVALID` 1_003_006_011；`EDU_PARAM_ERROR` 1_003_000_000 |

统一约定：`@Valid` 失败返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口必带 `@PreAuthorize("@ss.hasPermission('...')")`。
本表相对 `design.md` §2 的补全（每条都对应 `prd.md` 的功能描述与 `../cross/04-errors.md` 的既有定义，均登记在 §8）：`API-060` / `API-061` / `API-066` 补 `LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013；`API-062` / `API-067` / `API-068` 补 `LESSON_HAS_ATTENDANCE` 与 `LESSON_STATUS_INVALID`；`API-073` / `API-074` / `API-075` 补 `EDU_PARAM_ERROR` 与 `SCHEDULE_PLAN_STATUS_INVALID`；`API-072` 的 `LESSON_STATUS_INVALID` 取总表 1_003_006_004（`design.md` 该行写 1_003_006_003，与 `LESSON_HAS_ATTENDANCE` 撞号，见缺陷第 2 条）。此外所有写接口在租户宽限期届满后统一返回 `TENANT_EXPIRED_READONLY` 1_003_000_005（不加在单条接口行里）。

## 4. 数据模型与多租户口径

| 编号 | 表名 | 说明 | 继承基类 | 租户字段 | 校区字段 | 唯一键 / 索引 |
|---|---|---|---|---|---|---|
| TBL-09 | `edu_lesson` | 课次 | `TenantBaseDO` | `tenant_id` bigint NOT NULL DEFAULT 0 | 无 | `PRIMARY(id)`；`idx_tenant_class_date(tenant_id,class_id,lesson_date)`、`idx_tenant_teacher_date(tenant_id,teacher_id,lesson_date)`、`idx_tenant_date_status(tenant_id,lesson_date,status)` |
| TBL-10 | `edu_schedule_plan` | 排课计划 | `TenantBaseDO` | `tenant_id` | 无 | `PRIMARY(id)`；`idx_tenant_class(tenant_id,class_id,status)`、`idx_tenant_course(tenant_id,course_id)` |
| TBL-11 | `edu_schedule_rule` | 排课时段规则 | `TenantBaseDO` | `tenant_id` | 无 | `PRIMARY(id)`；`idx_tenant_plan(tenant_id,plan_id)` |

**一个校区 = 一个租户（D-02）**：无 `campus` 表、无 `campus_id` 字段；第二个校区 = 平台新开租户，数据物理隔离。`TenantLineInnerInterceptor` 自动追加 `tenant_id = ?`；流程图中任何写操作都不出现 `tenantId` 入参。

流程用到的字段与 PRD 字段清单逐项对应（全量字段表见 `design.md` §1）：

| 字段 | 所属表 | 流程中使用处 | PRD 出处 |
|---|---|---|---|
| `class_id`（空 = 私教/临时课） | TBL-09 | 新增课次、生成课次 | `prd.md` §4 TBL-09 |
| `schedule_id` | TBL-09 | 生成课次回写来源计划 | `prd.md` FR-05-10 |
| `course_id`、`dec_count`、`on_trial` | TBL-09 | 新增/生成课次；扣课时数默认 1.0 | `prd.md` FR-05-01、FR-05-10 |
| `teacher_id`、`classroom`、`lesson_date`、`start_time`、`end_time` | TBL-09 | 新增课次必填项、冲突判定字段 | `prd.md` FR-05-01 |
| `status` | TBL-09 | 取消 / 停课 / 复课 / 点名完成 | `prd.md` §4 TBL-09 |
| `source` | TBL-09 | 1 手工 / 2 批量 / 3 调课 | `prd.md` §4 TBL-09 |
| `open_reserve`、`reserve_capacity`、`max_per_student`、`min_students` | TBL-09 | FR-05-12 开放约课设置 | `prd.md` FR-05-12 |
| `conflict_flag`、`conflict_detail` | TBL-09 | FR-05-11 二次确认后落库 | `prd.md` FR-05-11 |
| `start_date`、`end_date`、`dec_lessons`、`lesson_count`、`exclude_holiday`、`status` | TBL-10 | FR-05-04 计划、FR-05-10 生成 | `prd.md` FR-05-04 |
| `week_day`、`start_time`、`end_time`、`classroom`、`teacher_id` | TBL-11 | FR-05-04 时段规则 | `prd.md` FR-05-04 |

## 5. 状态机

| 单据 | 状态值 | 名称 | 可迁移到 | 触发动作 | 拒绝错误码 |
|---|---|---|---|---|---|
| `edu_lesson.status` | 0 | 待上课 | 1 / 2 / 3 | 点名完成 / 取消 / 停课 | `LESSON_STATUS_INVALID` 1_003_006_004 |
| | 1 | 已上课 | 0 | 撤销点名 | `LESSON_HAS_ATTENDANCE` 1_003_006_003 |
| | 2 | 已取消 | — | 终态 | `LESSON_STATUS_INVALID` 1_003_006_004 |
| | 3 | 已停课 | 0 | 复课 | — |
| `edu_schedule_plan.status` | 0 | 草稿 | 1 | 生成课次成功 | `SCHEDULE_PLAN_STATUS_INVALID` 1_003_006_011 |
| | 1 | 已生成 | 2 | 停用 | 同上 |
| | 2 | 已停用 | — | 终态 | — |

## 6. 配置项与默认值、非功能数字

| 配置项 | 默认值 | 生效流程 |
|---|---|---|
| `lesson.conflict.mode` | `all_warn`（D-09） | FR-05-01、FR-05-10：`all_warn` 只告警，`teacher_hard` 拦老师冲突，`all_hard` 全拦 |
| `exclude_holiday`（计划级） | `b'0'` 关（D-05-05，按 `design.md` §1 字段表） | FR-05-10 生成课次 |
| `reservation.under-capacity-policy` | `1 照常上课`（D-36） | FR-05-12 设置的最低人数被约课侧消费 |
| `yudao.edu.tenant-expire-grace-days` | `7` | 全部写流程：宽限期后返回 `TENANT_EXPIRED_READONLY` 1_003_000_005 |
| `yudao.edu.export-max-rows` | `2000` | 课表导出（次要按钮，并入 FR-05-00 主图） |

| 非功能项 | 数字 |
|---|---|
| 课表日历 `API-065` | P95 ≤ 500ms（本模块自定目标，`../cross/05-nfr.md` 未登记，见缺陷清单第 11 条） |
| 今日冲突课次 `API-070` | P95 ≤ 200ms（`NFR-06`，`../cross/05-nfr.md:12`） |
| 单次生成课次 | ≤ 200 条，超出返回 `EDU_PARAM_ERROR` 0 条落库 |
| 单租户课次上限 | 30,000 条（`../cross/05-nfr.md:25` 已登记）；排课计划 ≤ 2,000 条为本目录按 2,000 班 × 15 条计划推导，`cross/05-nfr.md` 未登记，见缺陷清单第 12 条 |
| 并发 | 50 VU × 10min 错误率 < 0.1%（NFR-07）；同一老师同一时段并发保存由冲突校验拦截，确认后落库并写 `conflict_flag = 1` |

## 7. 禁止改动区

- `yudao-framework/**`、`yudao-dependencies/pom.xml`、根 `pom.xml` 的 `<dependencyManagement>`、`yudao-module-system/**`、`yudao-module-infra/**`、`TenantServiceImpl`、`TenantPackageServiceImpl`。
- `sql/mysql/ruoyi-vue-pro.sql`、`sql/mysql/quartz.sql`；`/admin-api/system/**`、`/admin-api/infra/**`；登录与 `/system/auth/get-permission-info` 返回结构。
- 既有接口：`API-060`~`API-078` 的路径、权限点、错误码一经定稿不得在本轮改动；`API-071`/`API-072` 由 14-reservation 与排课页共用，改契约要两边同步。
- 允许新增的接线只有三处：根 `pom.xml` `<modules>`、`yudao-server/pom.xml` 依赖、`application.yaml` 的 `yudao.edu.*`。

## 8. 文档缺陷清单（不在本目录修改，交回 PRD/设计维护人）

| # | 缺陷 | 证据 | 本目录的处理 |
|---|---|---|---|
| 1 | 05 README 把 PERM-051 `edu:reservation:update` 的用途写成「点名考勤修改」 | `README.md` §2 权限点表 | 按 `design.md` API-072 写为「课次开放约课设置」 |
| 2 | `LESSON_STATUS_INVALID` 的编码与 `LESSON_HAS_ATTENDANCE` 串号：`prd.md` FR-05-12 / `cross/06-acceptance.md` AC-05-12 / `14-reservation` FR-14-01 与 AC-14-01 写 1_003_006_003；`design.md` §2 API-072 也写 1_003_006_003；但 `../cross/04-errors.md` 定义 `LESSON_HAS_ATTENDANCE` = 1_003_006_003、`LESSON_STATUS_INVALID` = 1_003_006_004 | `../cross/04-errors.md` 第 35–36 行 | 全模块统一按总表写 `LESSON_STATUS_INVALID` = 1_003_006_004、`LESSON_HAS_ATTENDANCE` = 1_003_006_003；`design.md` §2 API-072 行、`prd.md` FR-05-12、`cross/06-acceptance.md` AC-05-12、`14-reservation` 两处共 5 个文件写 003 的 `LESSON_STATUS_INVALID` 需维护人改为 004（错误码是全局唯一登记，不能一码两名） |
| 3 | `exclude_holiday` 默认值冲突：正文说「默认开」，字段表说 `DEFAULT b'0'` | `prd.md` FR-05-11 vs `prd.md` §4 / `design.md` §1 / `sql/ddl.sql:50` | 按 `design.md` 定「默认关」，记入 D-05-05 |
| 4 | 节假日表缺失：`design.md` §5 第 2 条引用「节假日表日期」，但全仓无该表 DDL、字段与 `TBL-` 编号；`../cross/README.md:27` 的 `TBL-` 编号表上限为 28，且 `TBL-27` 已属 `14-reservation.edu_reservation`、`TBL-28` 属 `12-tutoring.edu_teacher_available`，无空号可分配 | `design.md` §5；`../cross/README.md:27`；`../14-reservation/design.md:7`；`../12-tutoring/design.md:7` | 记入 RISK-05-01 与 D-05-04，图中不出现该表的 `TBL-` 编号；编号需由文档维护人扩号后分配 |
| 5 | `API-060` / `API-061` 未列 `LESSON_CONFLICT_UNCONFIRMED`，但 FR-05-11 要求返回该错误码 | `design.md` §2 vs `prd.md` FR-05-11 | 接口表补齐该错误码 |
| 6 | `API-068` 未列 `LESSON_HAS_ATTENDANCE`，但 FR-05-05 要求已点名课次拒绝调课 | `design.md` §2 vs `prd.md` FR-05-05 | 接口表补齐该错误码 |
| 7 | PRD 无「删除课次」「删除排课计划」FR，但 PERM-046 / PERM-056 与 API-062 / API-075 都存在 | `prd.md` §3 vs `../cross/02-permissions.md` | 新增流程编号 FR-05-13 承接 |
| 8 | `API-071` 用 `edu:reservation:query`（PERM-012，属 14-reservation 菜单权限），本模块 README 权限点表未列 | `design.md` §2 API-071 行 | 索引表 A 下方注明，不计入本模块 9 个权限点 |
| 9 | 停课 / 复课没有专用接口：`design.md` §2 未单列，只能复用 `API-061` 的 `status` 字段（`0 ↔ 3`）；同一接口的错误码只列了 `LESSON_NOT_EXISTS`，未列 `LESSON_HAS_ATTENDANCE` 与 `LESSON_STATUS_INVALID` | `design.md` §2（19 个接口里无 stop / resume）vs `prd.md` FR-05-06 | 图按「停课 / 复课走 API-061、取消课次走 API-067」画，并在 FR-05-06 正文标注；实现票需确认复用口径 |
| 10 | `API-062`（删除课次）只列 `LESSON_NOT_EXISTS`，但已点名课次必须拒绝；`API-075`（删除排课计划）备注写「已生成课次时拒绝」，错误码列里却没有 `SCHEDULE_PLAN_STATUS_INVALID` | `design.md` §2 API-062 / API-075 行 | 图中按「已点名返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003、课次状态不允许返回 `LESSON_STATUS_INVALID` 1_003_006_004、计划已生成返回 `SCHEDULE_PLAN_STATUS_INVALID` 1_003_006_011」画，接口表同步补齐 |
| 11 | 课表日历 `API-065` 无非功能指标；`../cross/05-nfr.md` 的 `NFR-01` 是学员列表分页 `GET /admin-api/edu/student/page`，`NFR-06` 才是今日冲突课次，课表日历无对应 `NFR-` 编号 | `../cross/05-nfr.md:7-14` | 本目录只写自定目标 P95 ≤ 500ms，不挂 `NFR-` 编号；需维护人在总表补号 |
| 12 | 排课计划 ≤ 2,000 条为本目录推导值，`../cross/05-nfr.md` 单租户上限里没有该行 | `../cross/05-nfr.md:25` | 标注为推导值，不冒充已登记指标；需维护人确认或补号 |

## 9. 验收自检

- AC-A：本模块权限点 9 个（PERM-008、011、045、046、047、051、055、056、057），索引表 A 行数 9。
- AC-B：索引表 A 的 9 行指向 9 个 `.md`，每个文件含 ```mermaid `flowchart TD` 代码块。
- AC-C：抽查「约课设置」图（`FR-05-12-课次开放约课设置.md`）的 `API-071` / `API-072` 路径、方法、入参（含 `minStudents`）与 `design.md` §2 一致；错误码按总表 `LESSON_STATUS_INVALID` 1_003_006_004（`design.md` 该行的 003 撞号，见缺陷第 2 条）。「新增课次」图与 API-060 / TBL-09 / 1_003_006_013 一致。
- AC-D：`grep -rL "mermaid" docs/modules/05-schedule/flows/*.md` 输出为空。

## 10. 附录 A：本目录新增设计决策（D-）与风险（RISK-）

编号规则：`../cross/07-decisions.md` 的 `D-01–D-36` 与 `../cross/08-risks.md` 的 `RISK-01–RISK-15` 已全部占用，本目录不另占全局号，一律用模块局部号 `D-05-xx` / `RISK-05-xx`。若维护人扩号全局表，这批编号可一次性改挂 `D-37+` / `RISK-16+`，改的是编号不是结论。

| 编号 | 选了 A | 不选 B | 理由 |
|---|---|---|---|
| D-05-01 | 冲突二次确认由前端在同一抽屉内二次提交，请求带 `confirmConflict=true`；服务端不存「待确认」中间状态 | 服务端落临时表记录待确认草稿 | 确认是一次交互，落临时表要额外的过期清理与并发口径，收益为零 |
| D-05-02 | 生成课次整批原子：命中硬冲突或超过 200 条时 0 条落库 | 部分成功、失败的单独返回 | 半截课表最难收拾，教务无法判断哪些该重排 |
| D-05-03 | 开放约课设置批量提交时逐条校验 `status = 0`，任一条不合法整批拒绝 | 部分成功并返回失败列表 | 教务一次改一批，部分成功会让人误以为全改完，约课侧按错配置放号 |
| D-05-04 | `exclude_holiday` 依赖一张租户级节假日表（字段 `tenant_id` / `holiday_date` / `name` / `type`，唯一键 `(tenant_id, holiday_date)`；`TBL-` 编号未分配——编号表上限 28 且无空号，需维护人扩号后才能落表），归属 11-setting 维护，05 只读 | 用字典存节假日日期；或本轮隐藏该开关 | 字典项存不了「日期集合 + 范围查询」语义；AC-05-11 明确要求开关存在且可关闭，隐藏开关会让该验收无法执行 |
| D-05-05 | `exclude_holiday` 默认值定 `b'0'`（默认关） | 按 PRD 正文定默认开 | `design.md` §1 字段表、`prd.md` §4 字段表、`ddl.sql:50` 三处一致为 `b'0'`，PRD 正文一句「默认开」是笔误，按 design 为准并交回修正 |
| D-05-06 | 删除课次只做逻辑删除（`deleted = b'1'`），前置「未点名且 `status ∈ {0,2,3}`」 | 物理删除 | 点名、课消流水仍引用 `lesson_id`，物理删除会断掉课消追溯链 |
| D-05-07 | 删除排课计划只做逻辑删除，且只允许 `status ∈ {0,2}`；已生成（`status = 1`）须先停用；不级联删除已生成的课次 | 物理删除；级联删除课次 | 计划是课次的生成来源，删计划不应带走已经点名结算过的历史课次；级联删除不可逆 |

| 编号 | 风险 | 影响 | 处置 |
|---|---|---|---|
| RISK-05-01 | 节假日表未定义（D-05-04），且 `TBL-` 编号已用满、无空号可分配 | `exclude_holiday = true` 无法落地，AC-05-11 的「国庆当周不生成」无法验证 | 维护人扩号并分配编号、11-setting 落表前，`exclude_holiday` 只能存值不生效；实现票需先落地该表 |
| RISK-05-02 | 单次生成上限 200 条 vs 单租户课次 30,000 条 | 一个学期整期计划可能需多次生成，用户容易重复点「生成」造成重复课次 | 生成前按 `(class_id, lesson_date, start_time)` 查重；重复生成返回已存在条数，不新增 |

## 11. 方案审查意见处置（审查乙 2026-12-01，PR #5）

| 审查条目 | 处置 |
|---|---|
| `README.md:41` 称「与 `design.md` §2 一致」，但 `API-072` 的 `LESSON_STATUS_INVALID` 写了 1_003_006_004 | §3 标题去掉「一致」并写明错误码取值规则（第一轮曾按 `design.md` 取 1_003_006_003，第二轮按错误码唯一登记处统一为 1_003_006_004，见本节末「第二轮」） |
| `API-072` 入参漏 `minStudents` | 接口表补 `minStudents`；与 `prd.md` FR-05-12、`FR-05-12` 图、`edu_lesson.min_students` 四者对齐 |
| 建议新增 `TBL-27 edu_holiday` 与总表 `TBL-27 edu_reservation` 撞号 | 删掉该编号：节假日表改标「`TBL-` 编号未分配（编号表上限 28 且无空号）」，D-05-04、RISK-05-01、缺陷第 4 条同步改口径，并写明需维护人扩号 |
| `D-40–D-46` / `RISK-01–02` 绕过总表唯一编号 | 全部改模块局部号 `D-05-01…D-05-07` / `RISK-05-01`、`RISK-05-02`，含图内节点文本；§10 增编号规则说明 |
| `README.md:117` 课表日历错挂 `NFR-01` | 去掉 `NFR-` 编号，改标自定目标，登记缺陷第 11 条 |
| 排课计划 ≤ 2,000 条未进总表 | 标注为推导值并登记缺陷第 12 条；单租户课次 30,000 条仍引 `../cross/05-nfr.md:25` |

### 第二轮（审查乙 2026-12-01，HEAD a7d11f96a2）

| 审查条目 | 处置 |
|---|---|
| `README.md:65` 与 `:74` 对 `LESSON_STATUS_INVALID` 给出两个码、互相否定 | 取消「按接口分叉」的写法，§3 改成单一规则：错误码一律以 `../cross/04-errors.md` 为唯一登记处，`LESSON_STATUS_INVALID` 全模块统一 1_003_006_004；接口行、补全说明、`FR-05-12` 的图/节点表/AC/口径注四处同步为 004，`design.md` 的 003 只作为缺陷记录 |
| `FR-05-12:28,42,54,57` 与总表漂移 | 同上，四处全改 004；末条口径注写明「不照抄 `design.md` 撞号行，登记为缺陷第 2 条」 |
