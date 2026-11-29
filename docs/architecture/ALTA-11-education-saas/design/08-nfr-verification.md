# 08 · 非功能指标的验证方法（NFR Verification）

> 审查意见第 11 条：原 `05-config-and-nfr.md` 给了响应时间/并发/数据量/RPO-RTO 的数字，但没写**怎么证明**。
> 本文补齐：压测环境、数据构造、测量命令、可用性与备份验证方法。**指标本身仍以 `05-config-and-nfr.md` 为准，本文只讲验证。**

## 1. 验证环境

| 项 | 规格 | 说明 |
|---|---|---|
| 应用 | 2 核 4G × 1，JVM `-Xmx1g` | 与「单机构」目标规格一致，不做集群 |
| MySQL | 8.0，4G，`innodb_buffer_pool_size=768M` | 与远程测试环境同规格，数字才有意义 |
| Redis | 7.4，384M，`maxmemory-policy allkeys-lru` | 缓存命中率影响响应时间 |
| 数据量 | 见 §2，**必须先灌满再压** | 空库压测数字无效 |
| 压测工具 | `k6`（脚本入库 `scripts/perf/*.js`） | 也可用 `wrk`/`ab`，但 k6 能脚本化登录与鉴权 |
| 监控 | `application.yaml` 开 actuator + `p6spy` 关；MySQL `slow_query_log=ON, long_query_time=0.5` | 慢 SQL 是响应时间超标的第一嫌疑 |

**环境声明写进压测报告**，否则数字不可比。

## 2. 数据构造（目标量 = 单机构一年，与 `05-config-and-nfr.md` §4.3 完全一致）

| 表 | 目标行数 | 构造方式 |
|---|---|---|
| `edu_student` | 10,000 | 存储过程批量插，姓名 `学员{i}`，手机号 `1390000{i}`（唯一） |
| `edu_student_course` | 24,000 | 每学员 1–4 个账户 |
| `edu_lesson_consume` | 5,000,000 | **最关键的一张**：直接 INSERT 生成，`after_lessons` 按 `before+lessons` 递推 |
| `edu_attendance` | 5,000,000 | 每课次 10–30 条 |
| `edu_lesson` | 200,000 | 一年课次 |
| `edu_order` / `edu_payment` | 8,000 / 10,000 | 每学员 0.8 单 |

要求：

- 单租户内构造（`tenant_id=1`），再复制 2 个租户（`tenant_id=2,3`）各灌 1/5 量，用于验证**多租户下索引是否仍走 `tenant_id` 前缀**。
- 500 万流水 + 500 万点名的灌数在 2C4G 上约 30–60 分钟，属于一次性成本；灌完先执行 `ANALYZE TABLE`，再跑 §3 场景。
- 生成脚本入库：`scripts/perf/seed.sql`，可重复执行（先 `TRUNCATE` 再灌）。
- 构造后必须 `ANALYZE TABLE`，否则执行计划不准。

## 3. 压测场景与判定

| 场景 | 接口 | 并发 | 目标 P95 | 判定方式 |
|---|---|---|---|---|
| S1 学员列表 | `GET /edu/student/page?pageNo=1&pageSize=10` | 50 VU × 3min | ≤ 200ms（上限 300ms） | 首页 + 第 200 页各测一遍（深翻页是最容易超标的） |
| S2 课消流水 | `GET /edu/account/consume-page?studentCourseId=` | 50 VU × 3min | ≤ 200ms（上限 300ms） | 单账户 500 万流水的最坏情况 |
| S2b 欠课时清单 | `GET /edu/account/negative-page` | 50 VU × 3min | ≤ 200ms（上限 300ms） | 1 万学员中 `remaining_lessons < 0` 约 200 条 |
| S3 点名批量提交 | `POST /edu/attendance/batch-check`（30 条） | 20 VU × 3min | ≤ 500ms（上限 1000ms） | 事务 + 乐观锁重试 |
| S4 收款登记 | `POST /edu/payment/create` | 20 VU × 3min | ≤ 300ms（上限 500ms） | 写 + 账户更新 |
| S5 混合 | S1:S2:S3:S4 = 5:3:1:1 | 50 VU × 10min | 各场景不超自身阈值 | 长稳测试，看内存与连接池 |

**通过条件**（阈值一律以 `05-config-and-nfr.md` §4.1 为准，本文不改指标）：P95 达标 **且** 错误率 < 0.1% **且** 无慢 SQL（> 0.5s）**且** 10 分钟内存无持续增长。

## 4. 测量命令

```bash
# 单场景
k6 run --vus 50 --duration 3m scripts/perf/s1-student-page.js
# 混合场景
k6 run scripts/perf/mix.js
# 压测中同时抓慢 SQL
mysql -h127.0.0.1 -P13306 -uroot -p -e \
  "SELECT * FROM mysql.slow_log ORDER BY start_time DESC LIMIT 20"
# 执行计划核查（每条 list 接口的 SQL 都要跑一次）
EXPLAIN SELECT * FROM edu_lesson_consume
 WHERE tenant_id=1 AND student_course_id=123 ORDER BY occurred_time DESC LIMIT 10;
# 期望 key = idx_tenant_account_time，Extra 不含 Using filesort
```

k6 输出落 `.scratch/evidence/<票号>/perf-<日期>.json`，报告里贴摘要行（`http_req_duration p(95)`）。

## 5. 并发正确性验证（不只是快，还要对）

| 编号 | 场景 | 方法 | 期望 |
|---|---|---|---|
| C1 | 同一点名重复提交 | 同一 `attendanceId` 20 并发 | 只生成 1 条有效 `type=1` 流水（靠 `uk_tenant_active_attendance_type`） |
| C2 | 余额不足并发扣课 | 账户剩 1 课时，10 并发点名 | 成功 1 条，其余返回 `1_003_010_001` 或乐观锁重试后失败 |
| C3 | 重复收款提交 | 同一幂等键 10 并发 | 只落 1 条 `edu_payment` |
| C4 | 跨租户越权 | 用租户 A 的 token 请求租户 B 的 `studentId` | 返回「不存在」（`1_003_001_000`），**不能返回数据** |

C1–C3 写成集成测试（H2 + Redis），C4 写成单测 + 手工验证，结果贴 `.scratch/evidence/`。

## 6. 可用性与备份验证

| 编号 | 项 | 方法 | 期望 |
|---|---|---|---|
| A1 | 单实例重启 | `systemctl restart` 后立即压 S1 | 30s 内恢复 200 |
| A2 | MySQL 断开 | 停 MySQL 30s 再启 | 应用不崩，恢复后自愈；期间返回 500 而非挂死 |
| A3 | Redis 清空 | `FLUSHALL` | 功能正常（只变慢），说明缓存不是强依赖 |
| A4 | 备份可恢复 | `mysqldump` 全量 → 导入空库 → 抽查 22 张表行数 | 行数一致，`edu_lesson_consume` 抽样 `after = before + lessons` 全部成立 |
| A5 | RPO/RTO | 按 `05` 的 RPO ≤ 5 分钟 / RTO ≤ 1 小时演练一次 | 记录实际耗时 |

A4 是**上线闸门必做项**：没有恢复演练，不许发布。

## 7. 不做的验证（明确写清）

- 不做万级并发：产品是单机构私有部署，50 VU 已覆盖峰值 3 倍。
- 不做跨地域延迟测试：客户在国内单地域。
- 不做 7×24 长稳：MVP 阶段用 10 分钟混合场景替代。
