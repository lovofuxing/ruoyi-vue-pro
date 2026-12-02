# 错误码总表（72 条）

格式 `1_003_<模块段>_<序号>`，`1_003` 为 edu 模块段。全部定义在 `cn.iocoder.yudao.module.edu.enums.ErrorCodeConstants`，抛错用 `exception(ERROR_CODE)`；`@Valid` 失败统一 `EDU_PARAM_ERROR` 1_003_000_000。

| 错误码 | 编号 | 提示文案 | 分组 |
|---|---|---|---|
| `EDU_PARAM_ERROR` | `1_003_000_000` | 参数不正确：{} | 通用 |
| `EDU_CONCURRENT_CONFLICT` | `1_003_000_001` | 操作过于频繁，请稍后重试 | 通用 |
| `EDU_IDEMPOTENT_REPEAT` | `1_003_000_002` | 请勿重复提交 | 通用 |
| `TENANT_EXPIRED_READONLY` | `1_003_000_005` | 套餐已到期，当前为只读状态 | 通用 |
| `STUDENT_NOT_EXISTS` | `1_003_001_000` | 学员不存在 | 学员 |
| `STUDENT_MOBILE_DUPLICATE` | `1_003_001_002` | 该手机号已有学员，请确认是否重复 | 学员 |
| `STUDENT_STATUS_INVALID` | `1_003_001_003` | 学员当前状态不允许该操作 | 学员 |
| `STUDENT_HAS_ACCOUNT` | `1_003_001_004` | 学员存在有效课时账户，不能删除 | 学员 |
| `GUARDIAN_NOT_EXISTS` | `1_003_001_010` | 监护人不存在 | 学员 |
| `GUARDIAN_PRIMARY_REQUIRED` | `1_003_001_011` | 至少保留一个主联系人 | 学员 |
| `FOLLOW_UP_NOT_EXISTS` | `1_003_002_000` | 跟进记录不存在 | 线索 |
| `FOLLOW_UP_FINISHED` | `1_003_002_001` | 跟进已完成，不能修改 | 线索 |
| `TRIAL_NOT_EXISTS` | `1_003_003_000` | 试听记录不存在 | 线索 |
| `TRIAL_STATUS_INVALID` | `1_003_003_001` | 试听状态不允许该操作 | 线索 |
| `COURSE_NOT_EXISTS` | `1_003_004_000` | 课程不存在 | 课程 |
| `COURSE_CODE_DUPLICATE` | `1_003_004_001` | 课程编码已存在 | 课程 |
| `COURSE_DISABLED` | `1_003_004_002` | 课程已停用 | 课程 |
| `COURSE_REFERENCED` | `1_003_004_003` | 课程已被班级或订单引用，不能删除 | 课程 |
| `COURSE_PRICE_NOT_EXISTS` | `1_003_004_004` | 课程标准收费不存在 | 课程 |
| `COURSE_PRICE_REFERENCED` | `1_003_004_005` | 课程标准收费已被订单引用，不能删除 | 课程 |
| `CLASS_NOT_EXISTS` | `1_003_005_000` | 班级不存在 | 班级 |
| `CLASS_STUDENT_DUPLICATE` | `1_003_005_001` | 学员已在该班级 | 班级 |
| `CLASS_FULL` | `1_003_005_002` | 班级人数已满 | 班级 |
| `CLASS_STUDENT_NOT_EXISTS` | `1_003_005_003` | 班级学员不存在 | 班级 |
| `CLASS_STATUS_INVALID` | `1_003_005_004` | 班级当前状态不允许该操作 | 班级 |
| `LESSON_NOT_EXISTS` | `1_003_006_000` | 课次不存在 | 排课 |
| `LESSON_TEACHER_CONFLICT` | `1_003_006_001` | 老师在该时段已有课程 | 排课 |
| `LESSON_CLASSROOM_CONFLICT` | `1_003_006_002` | 教室在该时段已被占用 | 排课 |
| `LESSON_HAS_ATTENDANCE` | `1_003_006_003` | 课次已点名，不能调整 | 排课 |
| `LESSON_STATUS_INVALID` | `1_003_006_004` | 课次状态不允许该操作 | 排课 |
| `SCHEDULE_PLAN_NOT_EXISTS` | `1_003_006_010` | 排课计划不存在 | 排课 |
| `SCHEDULE_PLAN_STATUS_INVALID` | `1_003_006_011` | 排课计划当前状态不允许该操作 | 排课 |
| `SCHEDULE_PLAN_EMPTY_RULE` | `1_003_006_012` | 排课计划至少需要一条时段规则 | 排课 |
| `ATTENDANCE_NOT_EXISTS` | `1_003_007_000` | 点名记录不存在 | 点名 |
| `ATTENDANCE_REVOKE_EXPIRED` | `1_003_007_001` | 超过 60 天，不能撤销点名 | 点名 |
| `ATTENDANCE_STATUS_INVALID` | `1_003_007_002` | 点名状态不允许该操作 | 点名 |
| `LESSON_STUDENT_NOT_EXISTS` | `1_003_007_003` | 课次学员记录不存在 | 点名 |
| `ORDER_NOT_EXISTS` | `1_003_008_000` | 订单不存在 | 订单 |
| `ORDER_STATUS_INVALID` | `1_003_008_001` | 订单状态不允许该操作 | 订单 |
| `ORDER_AMOUNT_MISMATCH` | `1_003_008_002` | 订单金额与明细不一致 | 订单 |
| `COURSE_SALE_MODE_MISMATCH` | `1_003_008_003` | 该学员已有其他售卖形态的课时账户，不能混搭 | 订单 |
| `PAYMENT_NOT_EXISTS` | `1_003_009_000` | 收款记录不存在 | 收款退费 |
| `PAYMENT_AMOUNT_EXCEED` | `1_003_009_001` | 收款金额超过应收 | 收款退费 |
| `REFUND_AMOUNT_EXCEED` | `1_003_009_002` | 退费金额超过实收 | 收款退费 |
| `REFUND_LESSON_EXCEED` | `1_003_009_003` | 退费课时超过可退课时 | 收款退费 |
| `REFUND_NOT_EXISTS` | `1_003_009_004` | 退费单不存在 | 收款退费 |
| `ACCOUNT_NOT_EXISTS` | `1_003_010_000` | 课时账户不存在 | 账户 |
| `ACCOUNT_INSUFFICIENT` | `1_003_010_001` | 课时余额不足 | 账户 |
| `ACCOUNT_FROZEN` | `1_003_010_002` | 课时账户已冻结 | 账户 |
| `CONSUME_DUPLICATE` | `1_003_010_003` | 该点名已扣课，请勿重复操作 | 账户 |
| `ACCOUNT_BATCH_NOT_EXISTS` | `1_003_010_004` | 入账批次不存在 | 账户 |
| `RECONCILE_NOT_EXISTS` | `1_003_011_000` | 对账批次不存在 | 对账 |
| `RECONCILE_LOCKED` | `1_003_011_001` | 对账批次已锁定 | 对账 |
| `RECONCILE_HAS_DIFF` | `1_003_011_002` | 存在差异，不能确认 | 对账 |
| `CONFIG_KEY_NOT_EXISTS` | `1_003_012_000` | 配置项不存在 | 设置 |
| `IMPORT_ROW_ERROR` | `1_003_012_001` | 第 {} 行：{} | 设置 |
| `EXPORT_ROWS_EXCEED` | `1_003_012_002` | 导出数据超过 2000 行，请缩小范围 | 设置 |
| `HOLIDAY_DATE_DUPLICATE` | `1_003_012_003` | 该日期已登记为停课日期 | 设置 |
| `TEACHER_NOT_EXISTS` | `1_003_013_000` | 老师不存在 | 老师 |
| `TEACHER_REFERENCED` | `1_003_013_001` | 老师已有排课，不能删除 | 老师 |
| `TEACHER_USER_DUPLICATE` | `1_003_013_002` | 该用户已绑定其他老师档案 | 老师 |
| `CLASS_COURSE_DUPLICATE` | `1_003_005_005` | 该课程已关联本班 | 班级 |
| `CLASS_COURSE_NOT_EXISTS` | `1_003_005_006` | 班级未关联该课程 | 班级 |
| `CLASS_COURSE_NOT_ENROLLED` | `1_003_005_007` | 学员未报名该课程，不能进入本班 | 班级 |
| `LESSON_CONFLICT_UNCONFIRMED` | `1_003_006_013` | 存在排课冲突，需确认后才能保存 | 排课 |
| `RESERVATION_FULL` | `1_003_014_002` | 该时段约课人数已满 | 约课 |
| `RESERVATION_DUPLICATE` | `1_003_014_003` | 该学员当天已约过此时段 | 约课 |
| `RESERVATION_NOT_EXISTS` | `1_003_014_004` | 约课记录不存在 | 约课 |
| `TEACHER_AVAILABLE_NOT_EXISTS` | `1_003_014_005` | 私教可约时段不存在或已停用 | 私教约课 |
| `RESERVATION_NOT_OPEN` | `1_003_014_006` | 课次未开放约课、已满员或已过可约时间 | 班级约课 |
| `HOMEWORK_NOT_EXISTS` | `1_003_015_000` | 作业不存在 | 课后作业 |
| `HOMEWORK_STATUS_INVALID` | `1_003_015_001` | 作业当前状态不允许该操作 | 课后作业 |
| `HOMEWORK_RECORD_NOT_EXISTS` | `1_003_015_002` | 作业名单中没有该学员的记录 | 课后作业 |
