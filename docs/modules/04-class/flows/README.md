# 04 班级与分班 · 功能流程图（flows）

> 本目录只写文档：不改 `src/`、不建表、不执行 SQL；`prd.md` / `design.md` / `sql/` 仅在 Jonny 2026-12-01 三项终裁（错误码统一 004、`exclude_holiday` 默认关、`TBL-29 edu_holiday`）范围内同步修改，改后与流程图完全一致。
> 覆盖口径：索引表 A 的行数 = 本模块权限点数 = **4**（`../cross/02-permissions.md`：PERM-007 菜单 + PERM-042 / PERM-043 / PERM-044 按钮）。
> 编号：接口 `API-`、数据表 `TBL-`、权限点 `PERM-`、设计决策 `D-`；与本模块 `design.md`、`../cross/` 总表一一对应。

## 1. 索引表 A：按钮 → 权限点（分母 4，逐行覆盖）

| # | 按钮 | 所在页面 | 权限点 | 对应 FR | 图文件 | 涉及表 | 涉及接口 |
|---|---|---|---|---|---|---|---|
| 1 | 进入「班级管理」页、列表查询、查看详情 | 班级管理 `/academic/class` | `edu:class:query`（PERM-007） | FR-04-01 | [FR-04-00-班级列表与详情查询.md](FR-04-00-班级列表与详情查询.md) | TBL-07、TBL-08 | API-051、API-052、API-053、API-054 |
| 2 | 新增 | 班级管理列表页右上 | `edu:class:create`（PERM-042） | FR-04-01 | [FR-04-01a-新增班级.md](FR-04-01a-新增班级.md) | TBL-07、TBL-26 | API-048 |
| 3 | 修改（含分班、转班、退班、结课、教学参数、班级课程集合） | 班级管理行内「修改」、详情弹窗 | `edu:class:update`（PERM-044） | FR-04-01、FR-04-02、FR-04-03、FR-04-04、FR-04-05、FR-04-09、FR-04-10 | [FR-04-01b-编辑班级.md](FR-04-01b-编辑班级.md)、[FR-04-02-分班与转退班.md](FR-04-02-分班与转退班.md)、[FR-04-05-结课与取消.md](FR-04-05-结课与取消.md)、[FR-04-09-班级教学参数.md](FR-04-09-班级教学参数.md) | TBL-07、TBL-08、TBL-26 | API-049、API-055、API-056、API-057、API-058、API-079 |
| 4 | 删除 | 班级管理行内「删除」 | `edu:class:delete`（PERM-043） | FR-04-11（PRD 缺该 FR，见 §8） | [FR-04-11-删除班级.md](FR-04-11-删除班级.md) | TBL-07 | API-050 |

索引表 A 行数 = 4 = 权限点数 4（自检命令见 §9）。

## 2. 索引表 B：流程文件清单（7 篇）

| # | 图文件 | 对应 FR | 主按钮 | 权限点 | 是否有独立权限点 |
|---|---|---|---|---|---|
| 1 | [FR-04-00-班级列表与详情查询.md](FR-04-00-班级列表与详情查询.md) | FR-04-01 | 列表查询 / 详情 | `edu:class:query` | 是（PERM-007，菜单级） |
| 2 | [FR-04-01a-新增班级.md](FR-04-01a-新增班级.md) | FR-04-01 | 新增 | `edu:class:create` | 是（PERM-042） |
| 3 | [FR-04-01b-编辑班级.md](FR-04-01b-编辑班级.md) | FR-04-01 | 修改 | `edu:class:update` | 是（PERM-044） |
| 4 | [FR-04-02-分班与转退班.md](FR-04-02-分班与转退班.md) | FR-04-02、FR-04-03、FR-04-04、FR-04-06、FR-04-07 | 加入学员 / 批量加入 / 移出 / 转班 / 退班 | `edu:class:update` | 否（复用 PERM-044） |
| 5 | [FR-04-05-结课与取消.md](FR-04-05-结课与取消.md) | FR-04-05 | 开班 / 结课 / 取消班级 | `edu:class:update` | 否（复用 PERM-044） |
| 6 | [FR-04-09-班级教学参数.md](FR-04-09-班级教学参数.md) | FR-04-09 | 教学参数 8 项（在新增/编辑弹窗内） | `edu:class:update` | 否（复用 PERM-044） |
| 7 | [FR-04-11-删除班级.md](FR-04-11-删除班级.md) | FR-04-11（新增编号） | 删除 | `edu:class:delete` | 是（PERM-043） |

FR-04-08（不做主班标识）是范围约束、没有按钮，不单独出图，落点写在 FR-04-02 的「数据变化」节。
FR-04-10（班级课程集合）不再是独立动作：课程随班级基本信息一次提交（D-37），落点写在 FR-04-01a 与 FR-04-01b，原 `FR-04-10-班级关联课程.md` 已删除。
弹窗内的次要按钮（返回、取消、重置）并入各自主图，不单独出图。

## 3. 接口契约（本模块全量 12 个）

> `API-059` `/admin-api/edu/class/update-courses` 已作废（D-37）：编号留空、不复用、不转给其他接口；班级课程改为随 `API-048` / `API-049` 同一事务提交。本票新增 `API-079` 承接转班，故总数仍为 12。

| 编号 | 方法 | 路径 | 权限点 | 入参 | 出参 | 错误码 |
|---|---|---|---|---|---|---|
| API-048 | POST | `/admin-api/edu/class/create` | `edu:class:create` | EduClassSaveReqVO（含 `courseIds`、`courses`） | Long（新建主键） | `EDU_PARAM_ERROR` 1_003_000_000；`COURSE_NOT_EXISTS` 1_003_004_000；`COURSE_DISABLED` 1_003_004_002；`CLASS_COURSE_DUPLICATE` 1_003_005_005；`TEACHER_NOT_EXISTS` 1_003_013_000 |
| API-049 | PUT | `/admin-api/edu/class/update` | `edu:class:update` | EduClassSaveReqVO（含 `courseIds`、`courses`） | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_STATUS_INVALID` 1_003_005_004；`EDU_PARAM_ERROR` 1_003_000_000；`COURSE_NOT_EXISTS` 1_003_004_000；`COURSE_DISABLED` 1_003_004_002；`CLASS_COURSE_DUPLICATE` 1_003_005_005；`TEACHER_NOT_EXISTS` 1_003_013_000 |
| API-050 | DELETE | `/admin-api/edu/class/delete?id=` | `edu:class:delete` | id: Long | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000 |
| API-051 | GET | `/admin-api/edu/class/get?id=` | `edu:class:query` | id: Long | EduClassRespVO | `CLASS_NOT_EXISTS` 1_003_005_000 |
| API-052 | GET | `/admin-api/edu/class/page` | `edu:class:query` | EduClassPageReqVO | PageResult\<EduClassRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-053 | GET | `/admin-api/edu/class/simple-list` | `edu:class:query` | EduClassSimpleReqVO（可空） | List\<EduClassSimpleRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-054 | GET | `/admin-api/edu/class/student-page?classId=` | `edu:class:query` | EduClassStudentPageReqVO | PageResult\<EduClassStudentRespVO\> | `EDU_PARAM_ERROR` 1_003_000_000 |
| API-055 | POST | `/admin-api/edu/class/add-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_FULL` 1_003_005_002；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`CLASS_COURSE_NOT_ENROLLED` 1_003_005_007 |
| API-056 | PUT | `/admin-api/edu/class/remove-student` | `edu:class:update` | EduClassStudentReqVO | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_STUDENT_NOT_EXISTS` 1_003_005_003 |
| API-057 | POST | `/admin-api/edu/class/add-students` | `edu:class:update` | EduClassStudentBatchReqVO | EduClassStudentBatchRespVO | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_FULL` 1_003_005_002；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`CLASS_COURSE_NOT_ENROLLED` 1_003_005_007（逐人返回失败明细） |
| API-058 | GET | `/admin-api/edu/class/course-list?classId=` | `edu:class:query` | classId: Long | List\<EduClassCourseRespVO\> | `CLASS_NOT_EXISTS` 1_003_005_000 |
| API-079 | POST | `/admin-api/edu/class/transfer-student` | `edu:class:update` | EduClassStudentTransferReqVO（`studentId`、`sourceClassId`、`targetClassId`，**不含课程字段**） | Boolean | `CLASS_NOT_EXISTS` 1_003_005_000；`CLASS_STUDENT_NOT_EXISTS` 1_003_005_003；`CLASS_STUDENT_DUPLICATE` 1_003_005_001；`CLASS_STATUS_INVALID` 1_003_005_004；`CLASS_FULL` 1_003_005_002；`CLASS_COURSE_NOT_ENROLLED` 1_003_005_007；`EDU_PARAM_ERROR` 1_003_000_000 |

统一约定：`@Valid` 失败返回 `EDU_PARAM_ERROR` 1_003_000_000；租户由请求头 `tenant-id` 决定，出入参不出现 `tenantId`；每个写接口必带 `@PreAuthorize("@ss.hasPermission('...')")`。

本表相对 `design.md` §2 的补全（每条都能在 `../cross/04-errors.md` 找到唯一定义，均登记在 §8）：`API-049` 补 `CLASS_STATUS_INVALID` 1_003_005_004（总表 `:31`）；`API-055` / `API-057` 补 `CLASS_STATUS_INVALID` 1_003_005_004（同因）与 `CLASS_COURSE_NOT_ENROLLED` 1_003_005_007（D-37 入班报名校验，总表 `:70`）；`API-056` 补 `CLASS_STUDENT_NOT_EXISTS` 1_003_005_003（总表 `:30`）。补的都是总表已定义的码，本目录不新造任何错误码。此外所有写接口在租户宽限期届满后统一返回 `TENANT_EXPIRED_READONLY` 1_003_000_005（不加在单条接口行里）。

## 4. 数据模型与多租户口径

| 编号 | 表名 | 说明 | 继承基类 | 租户字段 | 校区字段 | 唯一键 |
|---|---|---|---|---|---|---|
| TBL-07 | `edu_class` | 班级 | `TenantBaseDO` | `tenant_id` bigint NOT NULL DEFAULT 0 | 无 | `PRIMARY(id)`；普通 `idx_tenant_status(tenant_id,status)`（`idx_tenant_course` 随 `course_id` 列一并删除，D-37） |
| TBL-08 | `edu_class_student` | 班级学员 | `TenantBaseDO` | `tenant_id` | 无 | `uk_tenant_class_student(tenant_id,class_id,student_id)`；普通 `idx_tenant_student(tenant_id,student_id)` |
| TBL-26 | `edu_class_course` | 班级课程集合（唯一班级—课程关系） | `TenantBaseDO` | `tenant_id` | 无 | `uk_tenant_class_course(tenant_id,class_id,course_id)`；普通 `idx_tenant_course(tenant_id,course_id)` |

**一个校区 = 一个租户（D-02）**：系统不存在 `campus` 表、不存在 `campus_id` 字段；第二个校区 = 平台新开一个租户，数据物理隔离。`TenantLineInnerInterceptor` 自动给 SQL 追加 `tenant_id = ?`，流程图中任何写操作都不出现 `tenantId` 入参。

流程用到的字段与 PRD 字段清单逐项对应（全量字段表见 `design.md` §1，本目录不复制）：

| 字段 | 所属表 | 流程中使用处 | PRD 出处 |
|---|---|---|---|
| `courseIds`（课程多选，1–50 门） | TBL-26 | 新增/编辑班级必填，至少 1 门 | `prd.md` §3 FR-04-01、FR-04-10 |
| `name` | TBL-07 | 新增/编辑班级必填，同租户内重名不拦截（PRD 未设唯一键） | `prd.md` §4 TBL-07 |
| `teacher_id`、`classroom` | TBL-07 | 新增/编辑班级；老师须存在（`TEACHER_NOT_EXISTS` 1_003_013_000） | `prd.md` §4 TBL-07 |
| `capacity` | TBL-07 | 新增默认 20，范围 1–500；分班容量校验 | `prd.md` FR-04-01 |
| `deduct_lessons`、`teach_lessons`、`lesson_minutes`、`min_open_students`、`leave_deduct_mode`、`absent_deduct`、`allow_online_select`、`capacity_overflow` | TBL-07 | FR-04-09 八项参数 | `prd.md` FR-04-09 |
| `status` | TBL-07 | 开班/结课/取消 | `prd.md` §4 TBL-07 |
| `class_id`、`student_id`、`consume_course_id`、`reason`、`join_date`、`quit_date`、`status` | TBL-08 | FR-04-02 分班与转退班 | `prd.md` FR-04-02、FR-04-07 |
| `class_id`、`course_id`、`dec_lessons`、`sort` | TBL-26 | FR-04-01 新增/编辑班级时随基本信息提交；`dec_lessons` 为该班该课的每次扣课数覆盖值 | `prd.md` FR-04-10 |

## 5. 状态机

| 单据 | 状态值 | 名称 | 可迁移到 | 触发动作 | 拒绝错误码 |
|---|---|---|---|---|---|
| `edu_class.status` | 0 | 招生中 | 1 / 3 | 开班 / 取消 | `CLASS_STATUS_INVALID` 1_003_005_004 |
| | 1 | 开课中 | 2 | 结课 | 同上 |
| | 2 | 已结课 | — | 终态 | — |
| | 3 | 已取消 | — | 终态 | — |
| `edu_class_student.status` | 1 | 在读 | 2 / 3 | 转出 / 退班 | `CLASS_STATUS_INVALID` 1_003_005_004 |
| | 2 | 已转出 | — | 终态 | — |
| | 3 | 已退班 | — | 终态 | — |

## 6. 配置项与默认值、非功能数字

| 配置项 | 默认值 | 生效流程 |
|---|---|---|
| `class.default-capacity` | `20` | FR-04-01a 新增班级的容量初值（范围 1–500）。归属**租户配置** `edu_tenant_config`，种子 `../cross/sql/V3__edu_config_seed.sql:21`，由 11-setting 维护与提供读写接口，不属平台 `yudao.edu.*`；04 只读该值 |
| `yudao.edu.tenant-expire-grace-days` | `7` | 全部写流程：宽限期后写接口返回 `TENANT_EXPIRED_READONLY` 1_003_000_005 |
| `yudao.edu.export-max-rows` | `2000` | 班级/学员列表导出（次要按钮，并入 FR-04-00 主图） |

| 非功能项 | 数字 |
|---|---|
| 班级分页 `API-052` | P95 ≤ 500ms，P99 ≤ 800ms（本票已登记为 `../cross/05-nfr.md` 的 `NFR-09`，与 `NFR-01` 学员列表分页分列；缺陷清单第 6 条已关闭） |
| 班级学员分页 `API-054` | P95 ≤ 500ms |
| 单租户班级数上限 | 2,000（按一个班 20 人、支撑在读学员 5,000 上限推导；已登记 `../cross/05-nfr.md` §2，缺陷清单第 7 条已关闭） |
| 单班级容量 | 1–500（`capacity`），默认 20（来自 `prd.md` FR-04-01，已登记，非本目录自定） |
| 并发 | 50 VU × 10min 错误率 < 0.1%（NFR-07）；同一 `(class_id, student_id)` 并发分班只落 1 条（唯一键 `uk_tenant_class_student`） |

## 7. 禁止改动区（本模块实现时同样适用）

- `yudao-framework/**`、`yudao-dependencies/pom.xml`、根 `pom.xml` 的 `<dependencyManagement>`、`yudao-module-system/**`、`yudao-module-infra/**`、`TenantServiceImpl`、`TenantPackageServiceImpl`。
- `sql/mysql/ruoyi-vue-pro.sql`、`sql/mysql/quartz.sql`；`/admin-api/system/**`、`/admin-api/infra/**`；登录与 `/system/auth/get-permission-info` 返回结构。
- 既有接口：`API-048`~`API-058` 与 `API-079` 的路径、权限点、错误码一经定稿不得在本轮改动（`API-059` 已作废，编号不复用）。
- 允许新增的接线只有三处：根 `pom.xml` `<modules>`、`yudao-server/pom.xml` 依赖、`application.yaml` 的 `yudao.edu.*`。

## 8. 文档缺陷清单（不在本目录修改，交回 PRD/设计维护人）

| # | 缺陷 | 证据 | 本目录的处理 |
|---|---|---|---|
| 1 | PRD 无「删除班级」功能点，但权限点 PERM-043 与接口 API-050 都存在 | `prd.md` §3 无删除条目；`../cross/02-permissions.md` PERM-043 | 新增流程编号 FR-04-11 承接，图中按 `design.md` 写 |
| 2 | PRD 功能清单编号乱序（FR-04-10 排在 FR-04-09 之前） | `prd.md` §3 第 11 行 | 本目录按编号排序引用，不改 PRD |
| 3 | `design.md` API-049 只列 `CLASS_NOT_EXISTS`，但开班/结课/取消需要状态校验 | `design.md` §2 API-049 行 vs `../cross/04-errors.md` `CLASS_STATUS_INVALID` 1_003_005_004 | 图中按 `CLASS_STATUS_INVALID` 1_003_005_004 写 |
| 4 | `design.md` 未定义删除班级的前置条件与级联范围 | `design.md` §2 API-050 只列 `CLASS_NOT_EXISTS` | 按本目录 D-04-03 定：仅终态班级可删、逻辑删除、不级联删子表 |
| 5 | ~~`design.md` API-048 入参只有 `EduClassSaveReqVO`，不含课程列表~~（**已关闭**，D-37） | `design.md` §2.1 `EduClassSaveReqVO` 已含 `courseIds` / `courses` | 新增班级与编辑班级均在同一事务写 `TBL-07` + `TBL-26`，原「关联课程独立动作」口径作废 |
| 6 | ~~班级分页 `API-052` 在 `../cross/05-nfr.md` 中无对应 `NFR-` 编号~~（**已关闭**） | `../cross/05-nfr.md` 已登记 `NFR-09` 班级分页、`NFR-10` 入班校验 | 本目录改引用 `NFR-09` / `NFR-10`，不再写「本模块自定目标」 |
| 7 | ~~单租户班级数上限 2,000 是本目录推导值，`../cross/05-nfr.md` 未登记~~（**已关闭**） | `../cross/05-nfr.md` §2 已补「单租户班级 2,000（按单租户在读学员 5,000、20 人/班推导）」 | 已登记，推导口径写在 `design.md` §8 与本目录 §6 |

## 9. 验收自检

- AC-A：本模块权限点 4 个（PERM-007、042、043、044），索引表 A 行数 4。
- AC-B：索引表 A 的 4 行指向 7 个 `.md`，每个文件含 ```mermaid `flowchart TD` 代码块。
- AC-C：抽查「新增班级」图（`FR-04-01a-新增班级.md`），`API-048` / `TBL-07` / `TBL-26` / `EDU_PARAM_ERROR` 1_003_000_000 与 `design.md` §2 一致（新增同事务写 `TBL-07` + `TBL-26`，`courseIds` 至少 1 门）。
- AC-D：`grep -rL "mermaid" docs/modules/04-class/flows/*.md` 输出为空。

## 10. 附录 A：本目录新增设计决策（D-）

编号规则：`../cross/07-decisions.md` 的 `D-01–D-38` 已全部占用，本目录不另占全局号，一律用模块局部号 `D-04-xx`。若维护人扩号全局表，这批编号可一次性改挂全局号，改的是编号不是结论。

| 编号 | 选了 A | 不选 B | 理由 |
|---|---|---|---|
| D-04-01 | 流程文件编号沿用 PRD 的 FR 编号；同一 FR 拆多图时加字母后缀（FR-04-01a / FR-04-01b）；PRD 没有 FR 的按钮接续新编号（FR-04-11 删除班级） | 另起一套 FL- 流水号重排 | 不制造两套同号不同义的编号，索引表「对应 FR」列可直接回查 PRD |
| D-04-02 | 已结课（2）/ 已取消（3）班级禁止编辑，后端返回 `CLASS_STATUS_INVALID` 1_003_005_004，前端按钮置灰 | 允许继续改容量与教学参数 | 结课是终态，改参数会让已发生的点名与课消口径漂移，事后无法解释 |
| D-04-03 | 删除班级只做逻辑删除（`deleted = b'1'`），前置条件为 `status ∈ {2,3}` 且无 `status = 1` 的在读学员；不级联删除 `edu_class_student` / `edu_class_course` | 物理删除 + 级联清理子表 | 课次、点名、课消流水仍引用 `class_id`，物理删除会让历史单据断链；在读学员先移出，避免删班后学员「凭空消失」 |
| D-04-04 | 新增/编辑班级在同一事务写 `TBL-07` + `TBL-26`：课程随基本信息用 `courseIds` + `courses` 提交，`API-059` 作废、编号不复用（D-37） | 保留主课程字段 + 关联课程独立页签与 `API-059` 全量覆盖接口 | 两套课程口径必然漂移：列表展示一套、可排课一套、扣课回退又是一套；主课程被移出集合后默认值无落脚处，且「有班级、无关联课程」的中间态需要页面兜底 |
| D-04-05 | 转班用独立接口 `API-079`，入参只有 `studentId` / `sourceClassId` / `targetClassId`，**不收任何课程字段**（D-38） | 复用 `API-055` 传 `reason=4` 并允许传 `consumeCourseId` | 允许传课程就等于允许换课：换课必须「退班 + 重新报名」，否则课时账户与报名课程对不上；独立接口才能把「同课程」写成契约约束 |

## 11. 方案审查意见处置（审查乙 2026-12-01，PR #5）

> 本节是历史处置记录。其中「新增班级只写 `TBL-07`、关联课程走 `API-059`」的口径已被 D-37 覆盖：`API-059` 作废，课程随 `API-048` / `API-049` 同事务提交，`FR-04-10-班级关联课程.md` 已删除。下表保留原文以便追溯，不作为当前契约。

| 审查条目 | 处置 |
|---|---|
| `FR-04-01a` 画成 `API-048` 后再调 `API-059`，两接口组合事务未定义 | 图为单表写入：`API-048` 只写 `TBL-07`，关联课程属 `FR-04-10` 的独立动作，记入 D-04-04；索引表 A 第 2 行的「涉及表 / 涉及接口」同步改为 `TBL-07` / `API-048` |
| `README.md:98` 班级分页错挂 `NFR-01`（总表 `NFR-01` 是学员列表分页） | 去掉 `NFR-` 编号，改标「本模块自定目标」，并登记缺陷清单第 6 条（班级分页、班级学员分页均无总表编号） |
| `class.default-capacity` 未纳入统一治理 | 经查已登记：租户配置种子 `../cross/sql/V3__edu_config_seed.sql:21`、`../11-setting/prd.md:128`；本目录补明归属（租户配置 `edu_tenant_config`，11-setting 维护，04 只读），不另立配置 |

### 第二轮（审查乙 2026-12-01，HEAD a7d11f96a2）

| 审查条目 | 处置 |
|---|---|
| `README.md:34` 标题称「与 `design.md` §2 一致」，但表内补了 `design.md` 未列的码 | 标题删掉「一致」；表后新增「补全清单」，逐条列出 `API-049`/`API-055`/`API-057` 的 `CLASS_STATUS_INVALID`、`API-056` 的 `CLASS_STUDENT_NOT_EXISTS`、`API-059` 的 `CLASS_COURSE_NOT_EXISTS`/`CLASS_COURSE_DUPLICATE`，每条都给 `../cross/04-errors.md` 行号 |
| `CLASS_COURSE_DUPLICATE 1_003_005_005` 无唯一定义处 | 与事实不符：`../cross/04-errors.md:67` 已定义 `CLASS_COURSE_DUPLICATE` = 1_003_005_005。缺的是 `design.md` §2 的 API-059 行未列该码，补全清单已注明「`design.md` 该行未列」，不新造编号 |
| 04 未像 05 那样登记「按总表补齐」的差异清单 | 已补：见 §3 表后「本表相对 `design.md` §2 的补全」，与 05 §3 同一写法 |
| `README.md:98-101` 非功能数字来源不在唯一登记处 | 与 05 口径对齐：`API-052`/`API-054` 标「本模块自定目标」（缺陷第 6 条）；班级数上限 2,000 标「推导值」（新增缺陷第 7 条）；单班容量 1–500 注明来自 `prd.md` FR-04-01 已登记，不再算自定 |
| `FR-04-01a:56` 验收点要求 `edu_class_course` 落 2 行，与单表写入矛盾 | AC-04-11 按 D-04-04 收窄为「`edu_class` 落 1 行、`edu_class_course` 不新增行」，关联课程落库改由 `FR-04-10` 验收 |
