# 01 销售线索 · 需求（PRD）

## 1. 业务目标

线索录入、分配、领取、移入/移出公有池、回收（线索 = `edu_student` 中 `status = 1 潜在` 的记录，见 D-01）。

## 2. 范围

- 线索录入、分配、领取、移入/移出公有池、回收（线索 = `edu_student` 中 `status = 1 潜在` 的记录，见 D-01）。
- 跟进记录与跟进任务：新增跟进、下一跟进时间、逾期任务列表。
- 试听：预约、结果登记、过期、转报名（转报名调用 08 订单模块开单）。
- 预警：未跟进、流失风险、欠费提醒（P1，本轮只定义菜单与权限点）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-01-01 | 线索录入：姓名 + 手机号必填；不生成业务编号（OP-01 已关闭，D-19 已定），对外展示「姓名 + 手机号后 4 位」；状态固定为 `1 潜在`，来源取字典 `edu_student_source`。 | AC-01-01、AC-01-02 |
| FR-01-02 | 线索分配与领取：校长/顾问主管可分配跟进人；顾问可领取公有池线索；已分配线索可移入公有池；超过 `student.recycle.days`（默认 15 天）无跟进自动回收并记入回收站。 | AC-01-03、AC-01-04 |
| FR-01-03 | 跟进记录：类型取字典 `edu_follow_type`，阶段取字典 `edu_follow_stage`，记录内容、下一跟进时间；已完成的跟进不可改内容，只能追加。 | AC-01-05 |
| FR-01-04 | 跟进任务：按下一跟进时间生成待办列表，逾期标红；列表按跟进时间升序，分页每页 20 条。 | AC-01-06 |
| FR-01-05 | 试听预约：填写学员、课程、老师、试听时间；状态机 `0 已预约 → 1 已体验 / 2 已过期 / 3 已取消`；超过试听时间 24 小时未登记结果由 `eduTrialExpireJob` 每日 03:00 置为 `2 已过期`。 | AC-01-07、AC-01-08 |
| FR-01-06 | 试听转报名：仅 `1 已体验` 可转，跳转 08 订单开单并回写 `trial.order_id`；重复转报名拒绝。 | AC-01-09 |
| FR-01-07 | 预警提醒（P1）：未跟进 = 距上次跟进 > `student.recycle.days`；流失风险 = 连续 2 次跟进无进展；欠费 = 订单 `paid_amount < receivable_amount` 超过 7 天。 | AC-01-10 |

## 4. 字段清单

### TBL-01 `edu_follow_up`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `type` | `varchar(20)` | NO | `NULL` | 跟进方式（字典 edu_follow_type） |
| `stage` | `varchar(20)` | YES | `NULL` | 跟进阶段（字典 edu_follow_stage） |
| `content` | `varchar(1000)` | YES | `NULL` | 沟通内容 |
| `planned_time` | `datetime` | YES | `NULL` | 计划下次跟进时间 |
| `finish_time` | `datetime` | YES | `NULL` | 完成时间 |
| `status` | `tinyint` | NO | `0` | 状态：0待跟进 1已完成 2已取消 |
| `track_user_id` | `bigint` | YES | `NULL` | 跟进人 |
| `course_id` | `bigint` | YES | `NULL` | 关联课程 |
| `next_remark` | `varchar(500)` | YES | `NULL` | 下次跟进备注 |
| `images` | `varchar(2000)` | YES | `NULL` | 图片 JSON 数组 |

### TBL-02 `edu_trial`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `course_id` | `bigint` | NO | `NULL` | 试听课程 |
| `class_id` | `bigint` | YES | `NULL` | 试听班级 |
| `lesson_id` | `bigint` | YES | `NULL` | 关联课次 |
| `trial_date` | `date` | NO | `NULL` | 试听日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `teacher_id` | `bigint` | YES | `NULL` | 试听老师 |
| `status` | `tinyint` | NO | `0` | 状态：0已预约 1已体验 2已过期 3已取消 |
| `converted` | `bit(1)` | NO | `b'0'` | 是否转化报名 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |

## 5. 流程

```mermaid
flowchart LR
  A[录入线索<br/>status=1 潜在] --> B{分配/领取}
  B --> C[跟进记录]
  C --> D{是否试听}
  D -- 是 --> E[试听预约 0]
  E --> F{结果}
  F -- 已体验 --> G[试听 1]
  F -- 未到/过期 --> H[试听 2 已过期]
  F -- 取消 --> I[试听 3 已取消]
  G --> J[转报名 → 08 开单]
  J --> K[02 学员 status=2 已报名]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-01-01 | 新增线索只填姓名与手机号即可保存，列表显示「姓名 + 手机号后 4 位」，不出现业务编号。 |
| AC-01-02 | 同一租户内手机号重复新增时返回 `STUDENT_MOBILE_DUPLICATE` 1_003_001_002，不落库。 |
| AC-01-03 | 顾问领取已被他人领取的线索返回 `STUDENT_STATUS_INVALID`，列表刷新后归属人不变。 |
| AC-01-04 | 把 `student.recycle.days` 改为 1 天后，构造 2 天无跟进的线索，跑一次回收任务，该线索 `track_user_id` 变为 NULL 且出现在公有池。 |
| AC-01-05 | 修改已完成跟进的内容返回 `FOLLOW_UP_FINISHED` 1_003_002_001。 |
| AC-01-06 | 待办列表按下一跟进时间升序，逾期的排在最前且带 `overdue=true`。 |
| AC-01-07 | 试听登记为已体验后再次登记返回 `TRIAL_STATUS_INVALID` 1_003_003_001。 |
| AC-01-08 | 构造试听时间 25 小时前且状态为 `0 已预约` 的记录，跑 `eduTrialExpireJob` 后状态为 `2 已过期`。 |
| AC-01-09 | 同一试听单转报名两次，第二次返回 `EDU_IDEMPOTENT_REPEAT` 1_003_000_002。 |
| AC-01-10 | 预警页（P1）按三类预警分页，三类数量与按条件直查 SQL 的计数一致。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 线索与学员同表（D-01）；学员编号已定（D-19 / OP-01 关闭）：不设业务编号，对外显示姓名 + 手机号后 4 位。
- 本模块不建自己的学员表，只读写 `edu_student` / `edu_student_guardian`（属于 02 模块）。
