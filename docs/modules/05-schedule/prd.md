# 05 排课与课次 · 需求（PRD）

## 1. 业务目标

课表：按周/月查看班级课次与老师课次。

## 2. 范围

- 课表：按周/月查看班级课次与老师课次。
- 排课：单次排课、批量排课、调课、停课；老师与教室冲突按 `lesson.conflict.mode` 处理（默认 `all_warn` 只警告）。
- 今日冲突课次：同日同老师或同教室时段重叠的课次列表（`FR-02`）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-05-01 | 排课：班级、老师、教室、开始/结束时间、课程必填；结束必须晚于开始；老师可选但选了必须存在。 | AC-05-01、AC-05-02 |
| FR-05-02 | 冲突检测三档：`all_warn` 老师与教室冲突都只警告、`teacher_hard` 老师冲突硬拦、`all_hard` 都硬拦；默认 `all_warn`（D-09）。 | AC-05-03、AC-05-04 |
| FR-05-03 | 冲突告警响应：保存成功时返回 `conflictWarnings[]`，元素含 `type`（teacher/classroom）、冲突课次 id、时间、名称。 | AC-05-05 |
| FR-05-04 | 批量排课：按周次规则一次生成最多 30 条课次，任一条硬冲突则整批失败。 | AC-05-06 |
| FR-05-05 | 调课：修改时间/老师/教室，已点名课次返回 `LESSON_HAS_ATTENDANCE`。 | AC-05-07 |
| FR-05-06 | 停课：状态置 `3 已停课`，已点名课次不可停。 | AC-05-08 |
| FR-05-07 | 今日冲突课次：判据为同日且（同老师 或 同教室）且时段重叠；课酬按点名去重（`FR-02`）。 | AC-05-09 |

## 4. 字段清单

### TBL-09 `edu_lesson`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `NULL` | 班级编号 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `teacher_id` | `bigint` | YES | `NULL` | 授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `lesson_date` | `date` | NO | `NULL` | 上课日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `seq_no` | `int` | YES | `NULL` | 第几次课 |
| `status` | `tinyint` | NO | `0` | 状态：0待上课 1已上课 2已取消 3已调课 |
| `source` | `tinyint` | NO | `1` | 来源：1手工 2批量 3调课 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |

## 5. 流程

```mermaid
flowchart LR
  A[选班级/老师/教室] --> B[排课]
  B --> C{冲突?}
  C -- 无 --> D[保存成功]
  C -- 有且 all_warn --> E[保存成功 + conflictWarnings]
  C -- 有且 hard --> F[拒绝 LESSON_TEACHER_CONFLICT]
  D --> G[到点上课]
  E --> G
  G --> H[点名 06]
  B --> I[调课/停课]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-05-01 | 结束时间早于开始时间返回 `EDU_PARAM_ERROR`。 |
| AC-05-02 | 选择不存在的老师返回 `TEACHER_NOT_EXISTS`。 |
| AC-05-03 | 默认 `all_warn` 下，老师同时间已有课，新课次保存成功且响应 `conflictWarnings` 非空。 |
| AC-05-04 | 把 `lesson.conflict.mode` 改为 `teacher_hard` 后，同样操作返回 `LESSON_TEACHER_CONFLICT` 1_003_006_001。 |
| AC-05-05 | 冲突告警元素含 `type`、`lessonId`、`startTime`、`endTime`、`name` 五个字段。 |
| AC-05-06 | 批量排课 30 条中有 1 条与已有课次硬冲突（`all_hard`），整批 0 条落库。 |
| AC-05-07 | 已点名课次调课返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003。 |
| AC-05-08 | 停已点名课次返回 `LESSON_STATUS_INVALID` 1_003_006_004。 |
| AC-05-09 | 构造同日同老师两节重叠课，今日冲突页返回 1 条，课酬按课次去重计 1 次。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 冲突模式默认值由 `teacher_hard` 改为 `all_warn`（D-09，Jonny 2026-11-29 裁决）。
