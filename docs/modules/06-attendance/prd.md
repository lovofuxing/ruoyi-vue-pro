# 06 点名与考勤 · 需求（PRD）

## 1. 业务目标

点名：出勤、缺勤、请假、补课四种结果；课次学员表同时承载名单、签到、实扣与消费课程（D-26）。

## 2. 范围

- 点名：出勤、缺勤、请假、补课四种结果；课次学员表同时承载名单、签到、实扣与消费课程（D-26）。
- 批量点名：一次提交整班点名结果，30 条以内同步返回。
- 撤销：点名后 60 天内可撤销，撤销写负向流水回补课时（联动 09）。
- 扣课规则：出勤扣、缺勤扣、请假不扣、补课不扣（D-05）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-06-01 | 点名名单：课次已有学员行直接展示；班级课次可一键从班级在读学员补齐，补课生手工插入（`class_id` 为空）。 | AC-06-01 |
| FR-06-02 | 单个点名：状态 `1 出勤 / 2 缺勤 / 3 请假 / 4 补课`；出勤与缺勤扣课时，请假与补课不扣。 | AC-06-02、AC-06-03 |
| FR-06-03 | 批量点名：一次最多 30 条，任一学员不属于该班则整批失败；30 条 P95 ≤ 1500ms。 | AC-06-04 |
| FR-06-04 | 重复扣课防护：同一 `lesson_student_id` 同一 `type` 只能存在一条有效流水（唯一键 `uk_tenant_active_lesson_student_type`）。 | AC-06-05 |
| FR-06-05 | 撤销：点名后 60 天内可撤销，返回 `ATTENDANCE_REVOKE_EXPIRED` 超期；撤销写 `type=2` 反向流水。 | AC-06-06、AC-06-07 |
| FR-06-06 | 补签：撤销后重新点名，允许追加新的有效流水。 | AC-06-08 |

## 4. 字段清单

### TBL-12 `edu_lesson_student`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `lesson_id` | `bigint` | NO | `NULL` | 课次编号 |
| `class_id` | `bigint` | YES | `NULL` | 班级编号；为空 = 补课/调课生 |
| `student_id` | `bigint` | NO | `NULL` | 学员编号 |
| `consume_course_id` | `bigint` | NO | `0` | 实际消费课程：扣课账户由此决定 |
| `consume_teacher_id` | `bigint` | NO | `0` | 实际消费老师：私教账户维度，班课为 0 |
| `status` | `tinyint` | NO | `0` | 状态：0未点名 1出勤 2缺勤 3请假 4补课 |
| `join_reason` | `tinyint` | NO | `1` | 加入原因：1班级名单 2约课 3补课 4调课（D-35） |
| `dec_lessons` | `decimal(4,1)` | NO | `0.0` | 实扣课时数 |
| `deducted` | `bit(1)` | NO | `b'0'` | 是否已扣课 |
| `check_time` | `datetime` | YES | `NULL` | 点名时间 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |
| `score` | `tinyint` | YES | `NULL` | 课堂评分 1-5 |
| `evaluation` | `varchar(200)` | YES | `NULL` | 课堂评价 |
| `remark` | `varchar(200)` | YES | `NULL` | 备注 |

### TBL-13 `edu_lesson_teacher`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `lesson_id` | `bigint` | NO | `NULL` | 课次编号 |
| `teacher_id` | `bigint` | NO | `NULL` | 老师编号 |
| `type` | `tinyint` | NO | `1` | 类型：1主讲 2助教 |
| `commission` | `decimal(10,2)` | NO | `0.00` | 本次课时费 |

## 5. 流程

```mermaid
flowchart LR
  A[课次 05] --> B[点名名单]
  B --> C{结果}
  C -- 出勤/缺勤 --> D[扣课时 → 09 流水]
  C -- 请假/补课 --> E[不扣课时]
  D --> F{60 天内?}
  F -- 是 --> G[撤销 → 反向流水]
  F -- 否 --> H[ATTENDANCE_REVOKE_EXPIRED]
  G --> I[补签]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-06-01 | 课次点名页列出该班全部在读学员，已点名学员展示状态与扣课结果。 |
| AC-06-02 | 标记出勤后账户 `remaining_lessons` 减 1，`edu_lesson_consume` 新增 `type=1`、`lessons=-1` 流水。 |
| AC-06-03 | 标记请假后账户余额不变，流水不新增扣减记录。 |
| AC-06-04 | 提交 31 条批量点名返回 `EDU_PARAM_ERROR`，0 条落库。 |
| AC-06-05 | 对同一课次学员并发 20 次扣课，最终只有 1 条有效 `type=1` 流水，其余返回 `CONSUME_DUPLICATE` 1_003_010_003。 |
| AC-06-06 | 撤销 61 天前的点名返回 `ATTENDANCE_REVOKE_EXPIRED` 1_003_007_001。 |
| AC-06-07 | 撤销成功后账户余额加 1，新增 `type=2` 反向流水，原流水 `status=2`。 |
| AC-06-08 | 撤销后重新点名，产生新的有效流水，余额只扣一次。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 扣课规则 D-05：出勤扣、缺勤扣、请假不扣、补课不扣；对应租户开关 `attendance.absent.deduct=true`、`attendance.leave.deduct=false`、`attendance.makeup.deduct=false`。
