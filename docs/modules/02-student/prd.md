# 02 学员 · 需求（PRD）

## 1. 业务目标

学员档案：编号、姓名、性别、生日、手机号、学校、年级、来源、状态；敏感字段（身份证、住址）按字段级权限脱敏。

## 2. 范围

- 学员档案：编号、姓名、性别、生日、手机号、学校、年级、来源、状态；敏感字段（身份证、住址）按字段级权限脱敏。
- 监护人：一个学员最多 3 个监护人，至少 1 个主联系人。
- 报读视图：按学员查看 09 模块的课时账户与批次，只读聚合。
- 导入导出：Excel 模板导入（同步，≤500 行）、按条件导出（≤2000 行）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-02-01 | 建档：姓名、手机号必填；学员编号按 `student.no.rule` 由序列表按 `(tenant_id, year)` 取号，默认 4 位年 + 4 位序号（`20260001`），禁止 `max() + 1`；改规则不回溯存量。 | AC-02-01、AC-02-02 |
| FR-02-02 | 档案编辑：姓名、性别、生日、学校、年级、来源、备注可改；学员编号不可改。 | AC-02-03 |
| FR-02-03 | 状态管理：`1 潜在 → 2 已报名 → 3 已结课 / 5 已流失`，`2 已报名 → 4 已退费`；非法迁移返回 `STUDENT_STATUS_INVALID`。 | AC-02-04 |
| FR-02-04 | 监护人：新增、编辑、删除、设主联系人；删除主联系人且还有其它监护人时返回 `GUARDIAN_PRIMARY_REQUIRED`。 | AC-02-05 |
| FR-02-05 | 字段级脱敏：无 `edu:student:sensitive` 权限时，身份证只返回前 6 后 4，住址只返回前 6 字。 | AC-02-06 |
| FR-02-06 | 导入：模板列固定 12 列，逐行校验手机号与编号，失败行写 `edu_import_log.fail_detail`（最多 500 条），成功的行落库。 | AC-02-07 |
| FR-02-07 | 导出：按当前筛选条件导出，超过 `yudao.edu.export-max-rows`（默认 2000）返回 `EXPORT_ROWS_EXCEED`；导出文件手机号默认脱敏（`yudao.edu.export-mask-sensitive=true`）。 | AC-02-08 |
| FR-02-08 | 删除：仅 `1 潜在` 且无有效课时账户可删；否则返回 `STUDENT_HAS_ACCOUNT`。 | AC-02-09 |

## 4. 字段清单

### TBL-03 `edu_student`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_no` | `varchar(32)` | NO | `NULL` | 学员编号，租户内唯一 |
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

### TBL-19 `edu_student_no_seq`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `year` | `int` | NO | `NULL` | 入学年份 |
| `current_no` | `int` | NO | `0` | 当年已用最大序号 |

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
| AC-02-01 | 新建学员后学员编号为 8 位纯数字，形如 `20260001`，无横杠与机构码。 |
| AC-02-02 | 同一年内第 10000 个学员取号返回 `EDU_PARAM_ERROR` 并提示年份序号用尽，不产生重复编号。 |
| AC-02-03 | 修改学员编号的请求被拒绝（字段不在 `EduStudentSaveReqVO` 中），返回 `EDU_PARAM_ERROR`。 |
| AC-02-04 | 把 `3 已结课` 直接改为 `1 潜在` 返回 `STUDENT_STATUS_INVALID` 1_003_001_003。 |
| AC-02-05 | 删除唯一主联系人返回 `GUARDIAN_PRIMARY_REQUIRED` 1_003_001_011。 |
| AC-02-06 | 用无 `edu:student:sensitive` 的账号请求详情，`idCard` 返回 `110101********1234` 形式。 |
| AC-02-07 | 导入 3 行、其中 1 行手机号重复，返回 `successRows=2, failRows=1`，失败明细含行号与原因。 |
| AC-02-08 | 筛选结果 2001 行时导出返回 `EXPORT_ROWS_EXCEED` 1_003_012_002。 |
| AC-02-09 | 删除有有效账户的学员返回 `STUDENT_HAS_ACCOUNT` 1_003_001_004。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 学员编号规则见 D-19，默认新 A（`20260001`），最终选项待 Jonny 拍板（OP-01）。
- 敏感字段定义见 `cross/02-permissions.md` 的字段级权限一节。
