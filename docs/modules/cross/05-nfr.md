# 非功能指标（NFR-01 – NFR-10）

## 1. 响应时间（P95；应用 2C4G，MySQL 2C4G，缓冲池 768M）

| 编号 | 场景 | 接口 | 目标 |
|---|---|---|---|
| NFR-01 | 学员列表分页（1 万学员/租户） | GET /admin-api/edu/student/page | P95 ≤ 500ms，P99 ≤ 800ms |
| NFR-02 | 课消流水分页（单租户 200 万条流水） | GET /admin-api/edu/student-course/consume-page | P95 ≤ 500ms |
| NFR-03 | 批量点名（30 条） | POST /admin-api/edu/lesson-student/batch-check | P95 ≤ 1500ms |
| NFR-04 | 收款登记 | POST /admin-api/edu/payment/create | P95 ≤ 800ms |
| NFR-05 | 欠课时清单 | GET /admin-api/edu/account/negative-page | P95 ≤ 200ms（上限 300ms） |
| NFR-06 | 今日冲突课次 | GET /admin-api/edu/lesson/conflict-today | P95 ≤ 200ms |
| NFR-07 | 混合读场景 50 VU × 10min | 上述查询接口混合 | 错误率 < 0.1%，无 > 0.5s 慢 SQL |
| NFR-08 | 数据导出（2000 行上限） | GET /admin-api/edu/*/export | P95 ≤ 3s，超出上限返回 1_003_012_002 |
| NFR-09 | 班级列表分页（单租户 2,000 班级，每行含课程集合） | GET /admin-api/edu/class/page | P95 ≤ 500ms，P99 ≤ 800ms；课程集合一次 `IN` 批量取，不做 N+1（D-37） |
| NFR-10 | 入班报名校验（单次入班 ≤ 2 次查询：课时账户 + 订单明细） | POST /admin-api/edu/class/add-student、/add-students | P95 ≤ 200ms（D-37） |

## 2. 数据量（单租户上限）

| 项 | 量 |
|---|---|
| 单租户学员 | 10,000 |
| 单租户班级 | 2,000（按单租户在读学员 5,000、20 人/班推导） |
| 单租户在读学员 | 5,000 |
| 单租户课时账户 | 12,000 |
| 单租户课消流水 | 2,000,000 |
| 单租户点名记录 | 400,000 |
| 单租户课次 | 30,000 |
| 单租户订单 | 4,000 |
| 单租户收款 | 5,000 |
| 平台租户数（首发） | 200 |

## 3. 并发

| 编号 | 要求 |
|---|---|
| C-01 | 同一 `lessonStudentId` 20 并发点名，只允许 1 条有效扣课流水（唯一索引 + 乐观锁） |
| C-02 | 课时账户扣减乐观锁重试 3 次，失败返回 `EDU_CONCURRENT_CONFLICT` 1_003_000_001 |
| C-03 | 50 VU 混合读 10 分钟无错误率劣化 |
| C-04 | 跨租户请求返回「不存在」，不泄露其他租户数据 |

## 4. 可用性与备份

| 编号 | 要求 |
|---|---|
| A-01 | 月可用性 ≥ 99.5% |
| A-02 | 每日 02:00 全量备份，保留 7 天 |
| A-03 | 恢复演练：备份 → 空库 → 抽查 25 表行数与账户余额恒等式 |
| A-04 | 套餐到期后只读，宽限 7 天（`yudao.edu.tenant-expire-grace-days`） |

## 5. 平台配置默认值（`yudao.edu.*`，11 项）

| 配置键 | 默认值 | 说明 |
|---|---|---|
| `yudao.edu.enabled` | `true` | 教育模块总开关 |
| `yudao.edu.attendance-revoke-days` | `60` | 点名撤销窗口（天） |
| `yudao.edu.student-recycle-days` | `15` | 线索回收天数默认值（租户未配置时） |
| `yudao.edu.export-max-rows` | `2000` | 单次导出最大行数 |
| `yudao.edu.export-mask-sensitive` | `true` | 导出是否脱敏手机号/身份证 |
| `yudao.edu.reconcile-batch-size` | `500` | 对账快照批量写入条数 |
| `yudao.edu.account-retry-times` | `3` | 扣课乐观锁重试次数 |
| `yudao.edu.tenant-expire-grace-days` | `7` | 套餐到期宽限天数 |
| `yudao.edu.order-no-prefix` | `DD` | 订单号前缀 |
| `yudao.edu.payment-no-prefix` | `SK` | 收款单号前缀 |
| `yudao.edu.refund-no-prefix` | `TK` | 退费单号前缀 |
