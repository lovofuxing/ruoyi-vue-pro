# 02 学员 · 需求（PRD）

## 1. 业务目标

学员档案：姓名、性别、生日、手机号、学校、年级、来源、状态；不设业务编号（OP-01 关闭，D-19），对外显示姓名 + 手机号后 4 位；敏感字段（身份证、住址）按字段级权限脱敏。

## 2. 范围

- 学员档案：姓名、性别、生日、手机号、学校、年级、来源、状态；不设业务编号（OP-01 关闭，D-19），对外显示姓名 + 手机号后 4 位；敏感字段（身份证、住址）按字段级权限脱敏。
- 监护人：一个学员最多 3 个监护人，至少 1 个主联系人。
- 报读视图：按学员查看 09 模块的课时账户与批次，只读聚合。
- 导入导出：Excel 模板导入（同步，≤500 行）、按条件导出（≤2000 行）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-02-01 | 建档：姓名、手机号必填；不生成业务编号（Jonny 2026-11-30 已定，D-19），列表、详情、导出统一显示姓名 + 手机号后 4 位，导出附 `id`；唯一性由姓名 + 手机号校验。 | AC-02-01、AC-02-02 |
| FR-02-02 | 档案编辑：姓名、性别、生日、学校、年级、来源、备注可改；不涉及业务编号字段（`edu_student` 无 `student_no` 列，D-19）。 | AC-02-03 |
| FR-02-03 | 状态管理：`1 潜在 → 2 已报名 → 3 已结课 / 5 已流失`，`2 已报名 → 4 已退费`；非法迁移返回 `STUDENT_STATUS_INVALID`。 | AC-02-04 |
| FR-02-04 | 监护人：新增、编辑、删除、设主联系人；删除主联系人且还有其它监护人时返回 `GUARDIAN_PRIMARY_REQUIRED`。 | AC-02-05 |
| FR-02-05 | 字段级脱敏：无 `edu:student:sensitive` 权限时，身份证只返回前 6 后 4，住址只返回前 6 字。 | AC-02-06 |
| FR-02-06 | 导入：模板列固定 12 列，逐行校验姓名与手机号，失败行写 `edu_import_log.fail_detail`（最多 500 条），成功的行落库。 | AC-02-07 |
| FR-02-07 | 导出：按当前筛选条件导出，超过 `yudao.edu.export-max-rows`（默认 2000）返回 `EXPORT_ROWS_EXCEED`；导出文件手机号默认脱敏（`yudao.edu.export-mask-sensitive=true`）。 | AC-02-08 |
| FR-02-08 | 删除：仅 `1 潜在` 且无有效课时账户可删；否则返回 `STUDENT_HAS_ACCOUNT`。 | AC-02-09 |

## 4. 字段清单

### TBL-03 `edu_student`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `name` | `varchar(50)` | NO | `NULL` | 姓名 |
| `gender` | `tinyint` | NO | `0` | 性别：0未知 1男 2女 |
| `birthday` | `date` | YES | `NULL` | 生日 |
| `mobile` | `varchar(20)` | YES | `NULL` | 手机号 |
| `avatar` | `varchar(512)` | YES | `NULL` | 头像 |
| `school` | `varchar(100)` | YES | `NULL` | 就读学校 |
| `grade` | `varchar(50)` | YES | `NULL` | 就读年级（字典 edu_grade） |
| `address` | `varchar(200)` | YES | `NULL` | 家庭住址 |
| `id_card` | `varchar(32)` | YES | `NULL` | 身份证号 |
| `source` | `varchar(50)` | YES | `NULL` | 来源（字典 edu_student_source） |
| `intention_level` | `varchar(20)` | YES | `NULL` | 意向级别（字典 edu_intention_level） |
| `status` | `tinyint` | NO | `1` | 状态：1潜在 2已报名 3已结课 4已退费 5已流失 |
| `track_user_id` | `bigint` | YES | `NULL` | 跟进人（system_users.id） |
| `learning_manager_id` | `bigint` | YES | `NULL` | 学管师（system_users.id） |
| `first_track_time` | `datetime` | YES | `NULL` | 首次跟进时间 |
| `last_track_time` | `datetime` | YES | `NULL` | 最近跟进时间 |
| `next_track_time` | `datetime` | YES | `NULL` | 下次跟进时间 |
| `enroll_time` | `datetime` | YES | `NULL` | 首次报名时间 |
| `tags` | `varchar(200)` | YES | `NULL` | 标签，逗号分隔 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `points` | `int` | NO | `0` | 积分（P1 启用） |

### TBL-04 `edu_student_guardian`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `name` | `varchar(50)` | NO | `NULL` | 监护人姓名 |
| `relation` | `varchar(20)` | NO | `NULL` | 关系（字典 edu_guardian_relation） |
| `mobile` | `varchar(20)` | NO | `NULL` | 手机号 |
| `is_primary` | `bit(1)` | NO | `b'0'` | 是否主联系人 |
| `remark` | `varchar(200)` | YES | `NULL` | 备注 |

## 5. 流程

```mermaid
flowchart LR
  A[01 线索] --> B[建档 status=1]
  B --> C[报名开单 08]
  C --> D[status=2 已报名]
  D --> E[课时账户 09]
  D --> F[结课 status=3]
  D --> G[退费 status=4]
  D --> H[流失 status=5]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-02-01 | 新建学员只填姓名与手机号即可保存，详情与列表均显示「姓名 + 手机号后 4 位」，不出现业务编号。 |
| AC-02-02 | 同一租户内姓名与手机号完全相同的学员再次建档返回 `STUDENT_MOBILE_DUPLICATE` 1_003_001_002，不落库。 |
| AC-02-03 | `edu_student` 无 `student_no` 列，`EduStudentSaveReqVO` / `EduStudentRespVO` 均无编号字段；列表、详情按姓名 + 手机号后 4 位展示，导出附 `id`。 |
| AC-02-04 | 把 `3 已结课` 直接改为 `1 潜在` 返回 `STUDENT_STATUS_INVALID` 1_003_001_003。 |
| AC-02-05 | 删除唯一主联系人返回 `GUARDIAN_PRIMARY_REQUIRED` 1_003_001_011。 |
| AC-02-06 | 用无 `edu:student:sensitive` 的账号请求详情，`idCard` 返回 `110101********1234` 形式。 |
| AC-02-07 | 导入 3 行、其中 1 行手机号重复，返回 `successRows=2, failRows=1`，失败明细含行号与原因。 |
| AC-02-08 | 筛选结果 2001 行时导出返回 `EXPORT_ROWS_EXCEED` 1_003_012_002。 |
| AC-02-09 | 删除有有效账户的学员返回 `STUDENT_HAS_ACCOUNT` 1_003_001_004。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 学员编号已定（D-19 / OP-01 关闭）：不设业务编号，`edu_student` 不含 `student_no` 字段与唯一键；对外显示姓名 + 手机号后 4 位。
- 敏感字段定义见 `cross/02-permissions.md` 的字段级权限一节。
