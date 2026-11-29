# 04 · 字段清单

> 口径沿用 ALTA-11 父任务的六类字段：
> ① 列表直接显示 ② 列表不显示、详情才有 ③ 表单可填但列表不展示 ④ 有权限才显示 ⑤ 页面不显示但 DOM/只读接口/导出里有 ⑥ 类型、必填、取值来源。
> 参考系统的逐页字段证据见 ALTA-13（销售中心）；本文是**本产品**的字段设计，不照抄参考系统。

## 0. 字段设计总则

- 业务表统一带框架字段：`id`、`creator`、`create_time`、`updater`、`update_time`、`deleted`、`tenant_id`；下表不再重复。
- 外键一律存 `bigint` ID，不建数据库外键；展示名由接口组装或前端字典翻译。
- 金额 `decimal(12,2)`；课时 `decimal(8,1)`。
- 状态/类型用 `tinyint` + 枚举类；来源/关系/阶段等可变选项用字典 `varchar`，字典键见 §10。
- 敏感字段（身份证、手机号、家庭住址）默认脱敏；导出是否脱敏由平台配置 `yudao.edu.export-mask-sensitive` 控制（默认 `true`，租户不可改）。

## 1. 学员 `edu_student`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| student_no | varchar(32) | 是 | 系统生成 | ✓ | ✓ | — | 租户内唯一，规则可配 |
| name | varchar(50) | 是 | 用户 | ✓ | ✓ | ✓ | 学员姓名 |
| gender | tinyint | 否 | 枚举 | ✓ | ✓ | ✓ | 0 未知 / 1 男 / 2 女 |
| birthday | date | 否 | 用户 | — | ✓ | ✓ | 用于生日提醒（P1） |
| mobile | varchar(20) | 否 | 用户 | ✓ | ✓ | ✓ | 学员本人手机；可为空 |
| avatar | varchar(512) | 否 | 上传 | ✓ | ✓ | ✓ | 走 infra_file |
| school | varchar(100) | 否 | 用户 | — | ✓ | ✓ | 就读学校 |
| grade | varchar(50) | 否 | 字典 | — | ✓ | ✓ | 就读年级 |
| address | varchar(200) | 否 | 用户 | — | ✓ | ✓ | 家庭住址，脱敏 |
| id_card | varchar(32) | 否 | 用户 | — | ✓ | ✓ | 身份证，脱敏；⑤ 导出默认脱敏 |
| source | varchar(50) | 否 | 字典 | ✓ | ✓ | ✓ | 来源渠道 `edu_student_source` |
| intention_level | varchar(20) | 否 | 字典 | ✓ | ✓ | ✓ | 意向级别 `edu_intention_level` |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 生命周期，见 05 §9.1 |
| track_user_id | bigint | 否 | 用户 | ✓ | ✓ | ✓ | 跟进人（系统用户） |
| learning_manager_id | bigint | 否 | 用户 | — | ✓ | ✓ | 学管师 |
| first_track_time | datetime | 否 | 系统 | — | ✓ | — | 首次跟进时间 |
| last_track_time | datetime | 否 | 系统 | — | ✓ | — | 最近跟进时间 |
| next_track_time | datetime | 否 | 系统 | ✓ | ✓ | — | 下次跟进时间，用于待办 |
| enroll_time | datetime | 否 | 系统 | — | ✓ | — | 首次报名时间 |
| tags | varchar(200) | 否 | 用户 | ✓ | ✓ | ✓ | 逗号分隔标签（P1 改关联表） |
| remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 备注 |
| points | int | 否 | 系统 | — | ✓ | — | 积分，P1 启用，首发恒 0 |

页面口径（学员列表）：

- ① 列表列默认：学员编号、姓名、性别、手机号、来源、意向级别、状态、跟进人、下次跟进时间、创建时间。
- ② 详情才有：生日、学校、年级、地址、身份证、首次跟进、最近跟进、报名时间、学管师、备注、积分、全部监护人。
- ③ 表单可填但列表不展示：生日、学校、年级、地址、身份证、备注、学管师。
- ④ 有权限才显示：手机号与身份证完整值（`edu:student:sensitive`）；公有池列表的手机号（`edu:student:pool:query`）。
- ⑤ 页面不显示但存在：`tenant_id`、`creator/updater`、`deleted`；导出含 `student_no、name、gender、mobile、source、status、track_user、create_time`。
- ⑥ 取值来源：`source`/`intention_level`/`grade` 来自**租户级教育字典** `edu_dict_data`（`dict_type` 分别为 `edu_student_source` / `edu_intention_level` / `edu_grade`，见 D-12；不读全局 `system_dict_*`）；`track_user_id` 关联 `system_users`；`status` 枚举。

筛选字段：姓名（模糊）、手机号（精确/后四位）、状态（多选）、来源（多选）、意向级别（多选）、跟进人（多选）、创建时间（区间）、下次跟进时间（区间）、是否在读（开关）。

## 2. 监护人 `edu_student_guardian`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| student_id | bigint | 是 | 关联 | — | ✓ | ✓ | 所属学员 |
| name | varchar(50) | 是 | 用户 | — | ✓ | ✓ | 监护人姓名 |
| relation | varchar(20) | 是 | 字典 | — | ✓ | ✓ | `edu_guardian_relation`：父/母/祖辈/其他 |
| mobile | varchar(20) | 是 | 用户 | ✓ | ✓ | ✓ | 主联系人手机号会展示在学员列表（脱敏） |
| is_primary | bit(1) | 是 | 用户 | — | ✓ | ✓ | 主联系人，唯一 |
| remark | varchar(200) | 否 | 用户 | — | ✓ | ✓ | 备注 |

规则：一个学员至少一个主联系人；切换主联系人时旧主联系人置 0；删除监护人至少保留一个。

## 3. 跟进 `edu_follow_up`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| student_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 学员 |
| type | varchar(20) | 是 | 字典 | ✓ | ✓ | ✓ | 电话/微信/到访/短信/上门/其他 |
| stage | varchar(20) | 是 | 字典 | ✓ | ✓ | ✓ | 建立联系/承诺到访/预约试听/完成试听/完成缴费 |
| content | varchar(1000) | 是 | 用户 | — | ✓ | ✓ | 沟通内容 |
| planned_time | datetime | 否 | 用户 | ✓ | ✓ | ✓ | 计划下次跟进 |
| finish_time | datetime | 否 | 系统 | ✓ | ✓ | — | 完成时间 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 待跟进 / 1 已完成 / 2 已取消；逾期由 planned_time 计算 |
| track_user_id | bigint | 是 | 系统 | ✓ | ✓ | ✓ | 跟进人 |
| course_id | bigint | 否 | 关联 | — | ✓ | ✓ | 关联课程（试听/报名意向） |
| next_remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 下次跟进备注 |
| images | varchar(2000) | 否 | 上传 | — | ✓ | ✓ | JSON 数组，最多 9 张 |

页面口径：列表显示学员姓名（关联）、类型、阶段、计划时间、完成时间、状态、跟进人；详情/时间轴显示内容、图片、下次备注；表单可填课程与图片但列表不展示；⑤ 导出含内容摘要（截断 200 字）与计划时间。

## 4. 试听 `edu_trial`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| student_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 学员 |
| course_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 试听课程 |
| class_id | bigint | 否 | 关联 | ✓ | ✓ | ✓ | 试听班级 |
| lesson_id | bigint | 否 | 关联 | — | ✓ | ✓ | 关联课次 |
| trial_date | date | 是 | 用户 | ✓ | ✓ | ✓ | 试听日期 |
| start_time / end_time | time | 是 | 用户 | ✓ | ✓ | ✓ | 时段 |
| teacher_id | bigint | 否 | 关联 | ✓ | ✓ | ✓ | 试听老师 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 已预约 / 1 已体验 / 2 已过期 / 3 已取消 |
| converted | bit(1) | 是 | 系统 | ✓ | ✓ | — | 是否转化报名 |
| remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 备注 |

## 5. 老师 `edu_teacher`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| user_id | bigint | 否 | 关联 | ✓ | ✓ | ✓ | 关联 `system_users.id`；关联后可用系统账号登录 |
| name | varchar(50) | 是 | 用户 | ✓ | ✓ | ✓ | 姓名 |
| mobile | varchar(20) | 是 | 用户 | ✓ | ✓ | ✓ | 手机号 |
| gender | tinyint | 否 | 枚举 | ✓ | ✓ | ✓ | 性别 |
| avatar | varchar(512) | 否 | 上传 | ✓ | ✓ | ✓ | 头像 |
| subject | varchar(100) | 否 | 字典 | ✓ | ✓ | ✓ | 科目，多选逗号分隔 |
| intro | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 简介 |
| sort | int | 是 | 用户 | ✓ | — | ✓ | 排序 |
| status | tinyint | 是 | 用户 | ✓ | ✓ | ✓ | 0 启用 / 1 停用 |

## 6. 课程 `edu_course`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| name | varchar(100) | 是 | 用户 | ✓ | ✓ | ✓ | 课程名 |
| code | varchar(50) | 否 | 用户 | ✓ | ✓ | ✓ | 课程编码，租户内唯一（可空） |
| class_type | tinyint | 是 | 枚举 | ✓ | ✓ | ✓ | 1 一对一 / 2 班课 |
| deduct_mode | tinyint | 是 | 枚举 | ✓ | ✓ | ✓ | 1 按课时 / 2 按天 |
| total_lessons | decimal(6,1) | 是 | 用户 | ✓ | ✓ | ✓ | 标准总课时（按天为 0） |
| lesson_minutes | int | 是 | 用户 | — | ✓ | ✓ | 单次课时长（分钟），默认 45 |
| unit_price | decimal(12,2) | 是 | 用户 | ✓ | ✓ | ✓ | 课时单价 |
| valid_days | int | 是 | 用户 | ✓ | ✓ | ✓ | 有效期天数，0=永久 |
| status | tinyint | 是 | 用户 | ✓ | ✓ | ✓ | 0 启用 / 1 停用 |
| sort | int | 是 | 用户 | ✓ | — | ✓ | 排序 |
| description | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 课程说明 |

## 7. 班级 `edu_class` / 班级学员 `edu_class_student`

班级：

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| course_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 所属课程 |
| name | varchar(100) | 是 | 用户 | ✓ | ✓ | ✓ | 班级名 |
| teacher_id | bigint | 否 | 关联 | ✓ | ✓ | ✓ | 班主任/授课老师 |
| classroom | varchar(50) | 否 | 用户 | ✓ | ✓ | ✓ | 教室 |
| capacity | int | 是 | 用户 | ✓ | ✓ | ✓ | 容量，默认 20 |
| planned_start_date | date | 否 | 用户 | ✓ | ✓ | ✓ | 计划开班 |
| planned_end_date | date | 否 | 用户 | ✓ | ✓ | ✓ | 计划结班 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 招生中 / 1 开课中 / 2 已结课 / 3 已取消 |
| student_count | int | 否 | 计算 | ✓ | ✓ | — | 在读人数（查询聚合，不落库） |

班级学员：

| 字段 | 类型 | 必填 | 来源 | 说明 |
|---|---|---|---|---|
| class_id | bigint | 是 | 关联 | 班级 |
| student_id | bigint | 是 | 关联 | 学员 |
| join_date | date | 是 | 用户 | 入班日期 |
| quit_date | date | 否 | 系统 | 退班/转班日期 |
| status | tinyint | 是 | 系统 | 1 在读 / 2 已转班 / 3 已退班 |

唯一键 `(tenant_id, class_id, student_id)`；退班再入班用「复活」更新，不新增行（避免逻辑删除与唯一键冲突）。

## 8. 课次 `edu_lesson`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| class_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 班级 |
| course_id | bigint | 是 | 冗余 | ✓ | ✓ | — | 课程（从班级冗余） |
| teacher_id | bigint | 否 | 关联 | ✓ | ✓ | ✓ | 授课老师 |
| classroom | varchar(50) | 否 | 用户 | ✓ | ✓ | ✓ | 教室 |
| lesson_date | date | 是 | 用户 | ✓ | ✓ | ✓ | 上课日期 |
| start_time / end_time | time | 是 | 用户 | ✓ | ✓ | ✓ | 时段 |
| seq_no | int | 否 | 系统 | — | ✓ | — | 第几次课 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 待上课 / 1 已上课 / 2 已取消 / 3 已调课 |
| source | tinyint | 是 | 系统 | — | ✓ | — | 1 手工 / 2 批量 / 3 调课 |
| remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 备注 |

## 9. 点名 `edu_attendance`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| lesson_id | bigint | 是 | 关联 | ✓ | ✓ | — | 课次 |
| class_id | bigint | 是 | 冗余 | ✓ | ✓ | — | 班级 |
| student_id | bigint | 是 | 关联 | ✓ | ✓ | — | 学员 |
| status | tinyint | 是 | 用户 | ✓ | ✓ | ✓ | 0 未点名 / 1 出勤 / 2 缺勤 / 3 请假 / 4 补课 |
| check_time | datetime | 否 | 系统 | — | ✓ | — | 点名时间 |
| operator_id | bigint | 否 | 系统 | — | ✓ | — | 操作人 |
| source | tinyint | 是 | 系统 | — | ✓ | — | 1 老师 / 2 前台 / 3 导入 |
| consume_status | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 未扣 / 1 已扣 / 2 已撤销 |
| remark | varchar(200) | 否 | 用户 | — | ✓ | ✓ | 备注 |

唯一键 `(tenant_id, lesson_id, student_id)`。

## 10. 课时账户 `edu_student_course`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| student_id | bigint | 是 | 关联 | ✓ | ✓ | — | 学员 |
| course_id | bigint | 是 | 关联 | ✓ | ✓ | — | 课程 |
| order_id / order_item_id | bigint | 是 | 关联 | ✓ | ✓ | — | 来源订单/明细 |
| purchased_lessons | decimal(8,1) | 是 | 系统 | ✓ | ✓ | — | 购买课时（缓存） |
| gift_lessons | decimal(8,1) | 是 | 系统 | ✓ | ✓ | — | 赠送课时（缓存） |
| consumed_lessons | decimal(8,1) | 是 | 系统 | ✓ | ✓ | — | 已消耗（缓存） |
| refunded_lessons | decimal(8,1) | 是 | 系统 | ✓ | ✓ | — | 退费作废（缓存） |
| expired_lessons | decimal(8,1) | 是 | 系统 | — | ✓ | — | 过期作废（缓存） |
| remaining_lessons | decimal(8,1) | 是 | 系统 | ✓ | ✓ | — | 剩余 = 购买+赠送−消耗−退费−过期 |
| negative_since | date | 否 | 系统 | — | ✓ | — | 首次转负日期，余额回正时清空（`FR-01` 欠课时清单的「欠课时起始日」） |
| valid_from / valid_to | date | 否 | 系统 | ✓ | ✓ | — | 有效期；valid_to 为空=永久 |
| deduct_mode | tinyint | 是 | 冗余 | — | ✓ | — | 扣课方式 |
| unit_price | decimal(12,2) | 是 | 冗余 | — | ✓ | — | 实付单价（用于退费） |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 1 有效 / 2 已耗尽 / 3 已过期 / 4 已退 / 5 冻结 |
| version | int | 是 | 系统 | — | — | — | 乐观锁 |

列表页口径（学员详情-报读课程 Tab）：课程、购买、赠送、已消、剩余、有效期、状态。金额单价仅详情可见（④）。

## 11. 课消流水 `edu_lesson_consume`

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| student_course_id | bigint | 是 | 关联 | ✓ | ✓ | — | 账户 |
| student_id / course_id | bigint | 是 | 冗余 | ✓ | ✓ | — | 学员/课程 |
| class_id / lesson_id / attendance_id | bigint | 否 | 关联 | ✓ | ✓ | — | 来源课次/点名 |
| type | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 购买 / 1 上课扣减 / 2 撤销 / 3 调整 / 4 赠送 / 5 退费 / 6 过期 |
| lessons | decimal(8,1) | 是 | 系统 | ✓ | ✓ | — | **有符号**：增加为正、扣减为负 |
| before_lessons / after_lessons | decimal(8,1) | 是 | 系统 | — | ✓ | — | 变动前后余额 |
| occurred_time | datetime | 是 | 系统 | ✓ | ✓ | — | 发生时间 |
| operator_id | bigint | 否 | 系统 | ✓ | ✓ | — | 操作人 |
| remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 原因（撤销/调整必填） |
| revoke_of_id | bigint | 否 | 系统 | — | ✓ | — | 被撤销的原流水 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 1 有效 / 2 已撤销 |

不变量：`after = before + lessons`；账户 `remaining = Σ(有效流水 lessons)`；同一 `attendance_id` 只允许一条 `type=1` 流水（唯一索引，`attendance_id` 为 NULL 的行不受限）。

## 12. 订单 `edu_order` / 明细 `edu_order_item`

订单：

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| order_no | varchar(32) | 是 | 系统 | ✓ | ✓ | — | 租户内唯一 |
| student_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 学员 |
| type | tinyint | 是 | 枚举 | ✓ | ✓ | ✓ | 1 新报 / 2 续费 / 3 办卡 / 4 物品 / 5 费用 |
| source | tinyint | 是 | 枚举 | — | ✓ | ✓ | 1 前台 / 2 导入 / 3 其他 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 待收款 / 1 部分收款 / 2 已收款 / 3 部分退费 / 4 已退费 / 5 已取消 |
| total_amount | decimal(12,2) | 是 | 系统 | ✓ | ✓ | — | 明细合计 |
| discount_amount | decimal(12,2) | 是 | 用户 | ✓ | ✓ | ✓ | 整单折扣 |
| receivable_amount | decimal(12,2) | 是 | 系统 | ✓ | ✓ | — | 应收 |
| paid_amount | decimal(12,2) | 是 | 系统 | ✓ | ✓ | — | 已收 |
| refund_amount | decimal(12,2) | 是 | 系统 | ✓ | ✓ | — | 已退 |
| salesperson_id | bigint | 否 | 用户 | ✓ | ✓ | ✓ | 业绩归属人 |
| deal_time | datetime | 是 | 用户 | ✓ | ✓ | ✓ | 成交时间，默认当前 |
| remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 对外备注 |
| internal_remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 对内备注（④ 仅内部角色） |
| attachments | varchar(2000) | 否 | 上传 | — | ✓ | ✓ | 附件 JSON |
| client_token | varchar(64) | 否 | 前端 | — | — | ✓ | 幂等键 |

明细：

| 字段 | 类型 | 必填 | 来源 | 说明 |
|---|---|---|---|---|
| order_id | bigint | 是 | 关联 | 订单 |
| item_type | tinyint | 是 | 枚举 | 1 课程 / 2 物品 / 3 费用 / 4 套餐 / 5 储值卡 |
| ref_id | bigint | 否 | 关联 | 课程/物品 ID |
| name | varchar(100) | 是 | 快照 | 下单时名称 |
| unit_price | decimal(12,2) | 是 | 用户 | 单价 |
| quantity | decimal(10,2) | 是 | 用户 | 数量（课程=课时数） |
| gift_quantity | decimal(10,2) | 是 | 用户 | 赠送课时，0 元 |
| discount_amount | decimal(12,2) | 是 | 用户 | 明细折扣 |
| amount | decimal(12,2) | 是 | 系统 | 单价×数量−折扣 |
| deduct_mode | tinyint | 否 | 快照 | 课程扣课方式 |
| valid_from / valid_to | date | 否 | 系统 | 账户有效期 |
| snapshot | varchar(1000) | 否 | 系统 | 商品快照 JSON |

## 13. 收款 `edu_payment` / 退费 `edu_refund`

收款：

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| payment_no | varchar(32) | 是 | 系统 | ✓ | ✓ | — | 租户内唯一 |
| order_id / student_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 订单/学员 |
| amount | decimal(12,2) | 是 | 用户 | ✓ | ✓ | ✓ | 收款金额 |
| method | tinyint | 是 | 枚举 | ✓ | ✓ | ✓ | 1 现金 / 2 微信 / 3 支付宝 / 4 POS / 5 银行转账 / 6 其他 |
| paid_time | datetime | 是 | 用户 | ✓ | ✓ | ✓ | 到账时间 |
| operator_id | bigint | 是 | 系统 | ✓ | ✓ | — | 经办人 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 1 有效 / 2 部分退款 / 3 全额退款 |
| transaction_no | varchar(64) | 否 | 用户 | — | ✓ | ✓ | 外部流水号 |
| remark | varchar(500) | 否 | 用户 | — | ✓ | ✓ | 备注 |
| client_token | varchar(64) | 否 | 前端 | — | — | ✓ | 幂等键 |

退费：

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 表单 | 说明 |
|---|---|---|---|---|---|---|---|
| refund_no | varchar(32) | 是 | 系统 | ✓ | ✓ | — | 租户内唯一 |
| order_id / payment_id / student_id | bigint | 是 | 关联 | ✓ | ✓ | ✓ | 关联 |
| amount | decimal(12,2) | 是 | 用户 | ✓ | ✓ | ✓ | 退费金额 |
| lessons | decimal(8,1) | 是 | 系统 | ✓ | ✓ | — | 冲减课时 |
| reason | varchar(500) | 是 | 用户 | ✓ | ✓ | ✓ | 原因 |
| refund_time | datetime | 是 | 用户 | ✓ | ✓ | ✓ | 退费时间 |
| operator_id | bigint | 是 | 系统 | ✓ | ✓ | — | 经办人 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | — | 0 待确认 / 1 已退款 / 2 已撤销 |
| client_token | varchar(64) | 否 | 前端 | — | — | ✓ | 幂等键 |

## 14. 对账 `edu_reconcile_batch` / `edu_reconcile_snapshot`

批次：

| 字段 | 类型 | 必填 | 来源 | 说明 |
|---|---|---|---|---|
| period | char(7) | 是 | 用户 | `yyyy-MM`，租户内唯一 |
| status | tinyint | 是 | 系统 | 0 已生成 / 1 已确认 / 2 已锁定 |
| account_count | int | 是 | 系统 | 账户数 |
| diff_count | int | 是 | 系统 | 差异账户数 |
| balance_lessons | decimal(12,1) | 是 | 系统 | 期末余额合计 |
| generated_time / confirmed_by / confirmed_time | — | 否 | 系统 | 生成与确认 |

快照：

| 字段 | 类型 | 必填 | 来源 | 说明 |
|---|---|---|---|---|
| period | char(7) | 是 | 关联 | 月份 |
| student_id / course_id / student_course_id | bigint | 是 | 关联 | 账户 |
| begin_lessons / end_lessons | decimal(8,1) | 是 | 系统 | 期初/期末 |
| purchased / gifted / consumed / refunded / expired | decimal(8,1) | 是 | 系统 | 当月发生额 |
| diff_lessons | decimal(8,1) | 是 | 系统 | 缓存与流水差额 |

## 15. 教育配置 `edu_tenant_config`

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| config_key | varchar(100) | 是 | 键，租户内唯一 |
| value | varchar(500) | 是 | 值（字符串，按类型解析） |
| remark | varchar(500) | 否 | 说明 |

## 16. 导入日志 `edu_import_log`（审查整改第 6 条补充）

> 原字段清单漏了这张表，导致「导入」验收无法引用统一字段口径。补章节如下。

| 字段 | 类型 | 必填 | 来源 | 列表 | 详情 | 说明 |
|---|---|---|---|---|---|---|
| biz_type | varchar(50) | 是 | 系统 | ✓ | ✓ | `student` / `order` / `account` |
| file_name | varchar(255) | 否 | 上传 | ✓ | ✓ | 原始文件名 |
| file_url | varchar(512) | 否 | 系统 | — | ✓ | `infra_file` 地址，保留 30 天 |
| total_rows | int | 是 | 系统 | ✓ | ✓ | 总行数 |
| success_rows | int | 是 | 系统 | ✓ | ✓ | 成功行数 |
| fail_rows | int | 是 | 系统 | ✓ | ✓ | 失败行数 |
| fail_detail | text | 否 | 系统 | — | ✓ | 失败明细 JSON `[{row, field, reason}]`，最多 500 条 |
| status | tinyint | 是 | 系统 | ✓ | ✓ | 0 处理中 / 1 成功 / 2 部分失败 / 3 失败 |
| operator_id | bigint | 否 | 系统 | ✓ | ✓ | 操作人 |

页面口径：列表显示业务类型、文件名、总/成功/失败行数、状态、操作人、时间；详情才有 `file_url` 与失败明细；④ 失败明细里的手机号/身份证按 §19 脱敏；⑤ 导出含失败明细。

## 17. 教育字典 `edu_dict_type` / `edu_dict_data`（审查整改第 9 条）

> 教育域字典**不再写全局 `system_dict_*`**（A 校字典项会污染 B 校），改为租户级表，见 D-12。

`edu_dict_type`：

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| name | varchar(100) | 是 | 字典名称 |
| type | varchar(100) | 是 | 字典类型，租户内唯一 |
| status | tinyint | 是 | 0 启用 / 1 停用 |
| remark | varchar(500) | 否 | 备注 |

`edu_dict_data`：

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| sort | int | 是 | 排序 |
| label | varchar(100) | 是 | 显示标签 |
| value | varchar(100) | 是 | 键值，`(dict_type, value)` 租户内唯一 |
| dict_type | varchar(100) | 是 | 所属字典类型 |
| status | tinyint | 是 | 0 启用 / 1 停用 |
| color_type | varchar(100) | 否 | 前端标签颜色 |
| css_class | varchar(100) | 否 | 前端样式 |
| remark | varchar(500) | 否 | 备注 |

规则：开通时由 `EduTenantInitService` 复制 8 个类型 + 54 条默认项；租户可增删改自己的项，**不影响其他租户**；字典项被业务数据引用（如某学员 `source=地推`）时**禁止删除**，只能停用。

## 18. 字典键清单（8 个类型）

| 字典类型 | 用途 | 默认项 |
|---|---|---|
| `edu_student_source` | 学员来源 | 地推、转介绍、线上、到访、其他 |
| `edu_intention_level` | 意向级别 | A/B/C/D |
| `edu_guardian_relation` | 监护关系 | 父、母、祖辈、其他 |
| `edu_follow_type` | 跟进方式 | 电话、微信、到访、短信、上门、其他 |
| `edu_follow_stage` | 跟进阶段 | 建立联系、承诺到访、预约试听、完成试听、完成缴费 |
| `edu_grade` | 就读年级 | 幼儿园、一年级…高三、成人 |
| `edu_subject` | 科目 | 语文、数学、英语、物理、化学、美术、书法、音乐、体育、其他 |
| `edu_pay_method` | 收款方式 | 1 现金、2 微信、3 支付宝、4 POS、5 银行转账、6 其他 |

> 新增字典项属于**数据变更，不改代码**；平台级枚举（系统状态等）仍用 `system_dict_*`，两者不混用。

## 19. 字段级权限（④ 类字段汇总）

| 字段 | 需要的权限 | 无权限时 |
|---|---|---|
| 学员手机号完整值 | `edu:student:sensitive` | 显示 `138****1234` |
| 学员身份证 | `edu:student:sensitive` | 显示 `110***********1234` |
| 订单对内备注 `internal_remark` | `edu:order:internal` | 不返回该字段 |
| 订单附件 | `edu:order:attachment` | 不返回附件列表 |
| 公有池手机号 | `edu:student:pool:query` | 显示 `-` |
| 老师手机号 | `edu:teacher:sensitive` | 脱敏 |
| 导入失败明细中的手机号/身份证 | 同 `edu:student:sensitive` | 脱敏后返回 |
