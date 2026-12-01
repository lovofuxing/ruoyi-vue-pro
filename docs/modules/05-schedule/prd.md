# 05 排课与课次 · 需求（PRD）

## 1. 业务目标

课表：按周/月查看班级课次与老师课次。

## 2. 范围

- 课表：按周/月查看班级课次与老师课次。
- 排课计划：班级 + 课程 + 起止日期 + 每周时段规则（周几 / 几点 / 教室 / 老师），一次生成整期课次（D-25）。
- 课次调整：单条改时间/老师/教室、调课、停课；保存时校验老师、教室、学员三类冲突并返回冲突明细，操作人二次确认后才落库并把课次标记为「带冲突」（D-32）。
- 今日冲突课次：同日同老师或同教室时段重叠的课次列表（`FR-02`）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-05-01 | 排课：班级、老师、教室、开始/结束时间、课程必填；结束必须晚于开始；老师可选但选了必须存在；课程必须是该班课程集合（04 模块 `edu_class_course`）内的一门，否则返回 `CLASS_COURSE_NOT_EXISTS` 1_003_005_006；私教课次 `class_id` 为空，不做该课程集合校验（D-37）。 | AC-05-01、AC-05-02、AC-05-13 |
| FR-05-02 | 冲突检测三档：`all_warn` 老师与教室冲突都只警告、`teacher_hard` 老师冲突硬拦、`all_hard` 都硬拦；默认 `all_warn`（D-09）。 | AC-05-03、AC-05-04 |
| FR-05-03 | 冲突告警响应：保存成功时返回 `conflictWarnings[]`，元素含 `type`（teacher/classroom）、冲突课次 id、时间、名称。 | AC-05-05 |
| FR-05-04 | 排课计划：班级、课程、起止日期、时段规则（星期 1-7、开始/结束、教室、老师）必填；课程必须是该班课程集合内的一门（`CLASS_COURSE_NOT_EXISTS` 1_003_005_006）；没有时段规则不允许生成；单次生成最多 200 条课次。 | AC-05-06、AC-05-13 |
| FR-05-10 | 生成课次：每条课次写入 `schedule_id`、`course_id`、`dec_count`（默认取计划或课程配置），冲突按 `lesson.conflict.mode` 处理。 | AC-05-10 |
| FR-05-05 | 调课：修改时间/老师/教室，已点名课次返回 `LESSON_HAS_ATTENDANCE`。 | AC-05-07 |
| FR-05-06 | 停课：状态置 `3 已停课`，已点名课次不可停。 | AC-05-08 |
| FR-05-11 | 排课保存即校验（D-32）：新建/修改课次与生成课次时校验老师冲突、教室冲突、学员冲突；有冲突时返回 `LESSON_CONFLICT_UNCONFIRMED` 1_003_006_013 与冲突明细，请求带 `confirmConflict=true` 时允许落库并写 `conflict_flag=1`、`conflict_detail`；排课抽屉的「排除节假日」开关默认关（`exclude_holiday`，默认 `b'0'`），开启后按 `TBL-29 edu_holiday` 跳过机构登记的停课日期。 | AC-05-11 |
| FR-05-12 | 课次开放约课设置（D-35）：课次上维护 `open_reserve`（0/1）、`reserve_capacity`（0 = 取班级容量，1-500）、`max_per_student`（1-10）、`min_students`（0 = 取班级 `min_open_students`，1-500 覆盖）；约课管理与排课页共用同一接口，已开课课次不允许修改（`LESSON_STATUS_INVALID` 1_003_006_004）。 | AC-05-12 |
| FR-05-07 | 今日冲突课次：判据为同日且（同老师 或 同教室）且时段重叠；课酬按点名去重（`FR-02`）。 | AC-05-09 |

## 4. 字段清单

### TBL-09 `edu_lesson`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | YES | `NULL` | 班级编号；为空 = 私教课或临时课 |
| `schedule_id` | `bigint` | YES | `NULL` | 排课计划编号；手工排课为空 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号（冗余） |
| `dec_count` | `decimal(4,1)` | NO | `1.0` | 本次应扣课时数 |
| `on_trial` | `bit(1)` | NO | `b'0'` | 是否试听课次 |
| `teacher_id` | `bigint` | YES | `NULL` | 授课老师 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `lesson_date` | `date` | NO | `NULL` | 上课日期 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `seq_no` | `int` | YES | `NULL` | 第几次课 |
| `status` | `tinyint` | NO | `0` | 状态：0待上课 1已上课 2已取消 3已停课 |
| `source` | `tinyint` | NO | `1` | 来源：1手工 2批量 3调课 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |
| `open_reserve` | `bit(1)` | NO | `b'0'` | 是否开放约课：1 开放（D-35） |
| `reserve_capacity` | `int` | NO | `0` | 本课次可约人数上限；0 = 取班级容量 |
| `max_per_student` | `int` | NO | `1` | 每名学员本课次可约次数上限 |
| `min_students` | `int` | NO | `0` | 最低开课人数：0 = 取班级 min_open_students，1-500 覆盖（D-36） |
| `conflict_flag` | `bit(1)` | NO | `b'0'` | 是否带冲突保存：1 是（D-32） |
| `conflict_detail` | `varchar(1000)` | YES | `NULL` | 冲突明细快照（老师/教室/学员） |

### TBL-10 `edu_schedule_plan`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `class_id` | `bigint` | NO | `0` | 班级编号，0 = 私教/无班计划 |
| `course_id` | `bigint` | NO | `NULL` | 课程编号 |
| `name` | `varchar(100)` | NO | `NULL` | 计划名称 |
| `start_date` | `date` | NO | `NULL` | 计划开始日期 |
| `end_date` | `date` | NO | `NULL` | 计划结束日期 |
| `dec_lessons` | `decimal(4,1)` | NO | `1.0` | 每次扣课时数（默认值，可逐课次调整） |
| `lesson_count` | `int` | NO | `0` | 预排课次数量 |
| `exclude_holiday` | `bit(1)` | NO | `b'0'` | 是否排除节假日 |
| `conflict_result` | `varchar(1000)` | YES | `NULL` | 生成时冲突检查结果摘要 |
| `status` | `tinyint` | NO | `0` | 状态：0草稿 1已生成 2已停用 |
| `remark` | `varchar(500)` | YES | `NULL` | 备注 |

### TBL-11 `edu_schedule_rule`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `plan_id` | `bigint` | NO | `NULL` | 排课计划编号 |
| `week_day` | `tinyint` | NO | `1` | 星期几：1 周一 … 7 周日 |
| `start_time` | `time` | NO | `NULL` | 开始时间 |
| `end_time` | `time` | NO | `NULL` | 结束时间 |
| `classroom` | `varchar(50)` | YES | `NULL` | 教室 |
| `teacher_id` | `bigint` | YES | `NULL` | 授课老师 |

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
| AC-05-06 | 排课计划没有时段规则时点生成返回 `SCHEDULE_PLAN_EMPTY_RULE` 1_003_006_012，0 条课次落库。 |
| AC-05-11 | ① 同一老师同一时段新建课次，首次保存返回 `LESSON_CONFLICT_UNCONFIRMED` 与冲突课次明细，带 `confirmConflict=true` 重试成功且 `conflict_flag=1`；② 在 `edu_holiday`（`TBL-29`）为 10-01 至 10-07 各登记 1 条停课日期；③ 对覆盖国庆的排课计划，`exclude_holiday=1` 生成课次时跳过这 7 天、`exclude_holiday=0` 时照常生成这 7 天的课次。 |
| AC-05-12 | 对已开课课次设置 `open_reserve=1` 返回 `LESSON_STATUS_INVALID` 1_003_006_004；`reserve_capacity=0` 保存后按班级容量计算可约人数；`max_per_student=11` 被拒。 |
| AC-05-10 | 一条「每周三 18:00」计划生成 8 周课次，每条 `schedule_id` 指向该计划且 `dec_count=1.0`。 |
| AC-05-13 | 排课范围：班级课程集合 = {数学}，手工新建 `course_id=语文` 的课次返回 `CLASS_COURSE_NOT_EXISTS` 1_003_005_006，课次不落库；同样条件下排课计划保存 `course_id=语文` 返回同一错误码，计划与时段规则均不落库；私教课次 `class_id` 为空时不受该约束。 |
| AC-05-07 | 已点名课次调课返回 `LESSON_HAS_ATTENDANCE` 1_003_006_003。 |
| AC-05-08 | 停已点名课次返回 `LESSON_STATUS_INVALID` 1_003_006_004。 |
| AC-05-09 | 构造同日同老师两节重叠课，今日冲突页返回 1 条，课酬按课次去重计 1 次。 |

## 7. 状态机

见 `design.md` 第 3 节。

## 8. 待决项与说明

- 冲突模式默认值由 `teacher_hard` 改为 `all_warn`（D-09，Jonny 2026-11-29 裁决）。
