# 05 · 配置项与非功能指标

## 1. 配置分两层

| 层 | 位置 | 谁改 | 生效 |
|---|---|---|---|
| 平台级（全局） | `application.yaml` / `application-local.yaml` | 研发、运维 | 重启 |
| 租户级（业务） | 表 `edu_tenant_config`（每租户一份） | 校长/管理员在「教育配置」页 | 保存即生效（缓存刷新） |

**不使用 `infra_config`**：它是全局表、无 `tenant_id`，把租户配置塞进去会串数据。

## 2. 平台级配置（`application.yaml`）

```yaml
yudao:
  edu:
    enabled: true
    # 点名撤销窗口（天）
    attendance-revoke-days: 60
    # 学员自动回收（天，0 关闭）
    student-recycle-days: 15
    # 导出单次上限（行）
    export-max-rows: 2000
    # 导出是否脱敏
    export-mask-sensitive: true
    # 对账生成每批账户数
    reconcile-batch-size: 500
    # 课时账户并发重试次数
    account-retry-times: 3
    # 租户套餐到期宽限（天），0 = 到期即只读
    tenant-expire-grace-days: 7
    # 单号前缀
    order-no-prefix: DD
    payment-no-prefix: SK
    refund-no-prefix: TK
```

## 3. 租户级配置项（`edu_tenant_config`）

| config_key | 含义 | 类型 | 默认值 | 取值范围 |
|---|---|---|---|---|
| `student.no.rule` | 学员编号规则 | string | `S{yyyyMMdd}{seq4}` | 含 `{yyyyMMdd}`、`{seq4}` 占位 |
| `attendance.absent.deduct` | 缺勤是否扣课 | bool | `true` | true/false |
| `attendance.leave.deduct` | 请假是否扣课 | bool | `false` | true/false |
| `attendance.makeup.deduct` | 补课是否扣课 | bool | `false` | true/false |
| `attendance.allow-negative` | 允许扣成负课时 | bool | `true` | true/false |
| `account.deduct.order` | 非赠课批次排序 | enum | `expire_first` | `expire_first` / `purchase_first`（`gift_first` 已废弃，与 `account.gift.deduct-last` 互斥） |
| `account.gift.deduct-last` | 赠课最后扣 | bool | `true` | true/false；与 `account.deduct.order` 组成三步判定链，唯一口径见 `requirements/03-functional-spec.md` §7.5 |
| `order.allow-partial-pay` | 允许部分收款 | bool | `true` | true/false |
| `order.auto-create-account` | 收满自动建账户 | bool | `true` | true/false |
| `refund.need-approve` | 退费需审批（D-15） | bool | `false` | true/false；`true` 时退费单 `0 待确认`，需 `edu:refund:confirm` 才写负流水 |
| `refund.max-days` | 可退费天数（0=不限） | int | `90` | 0-3650；超期走线下特批 |
| `class.default-capacity` | 班级默认容量 | int | `20` | 1-500 |
| `lesson.conflict.mode` | 冲突处理（D-09） | enum | `all_warn` | `all_warn`（老师/教室均只警告）/ `teacher_hard`（老师硬拦截、教室警告）/ `all_hard`（均硬拦截） |
| `student.recycle.days` | 未跟进回收天数（覆盖平台值） | int | `15` | 0-365 |
| `student.pool.enabled` | 启用公有池 | bool | `true` | true/false |
| `trial.remind.hours` | 试听提前提醒（小时） | int | `24` | 0-72 |
| `dashboard.show-finance` | 工作台金额可见矩阵 | string | `edu_principal:all,edu_finance:all,edu_consultant:self` | 逗号分隔 `角色:范围`，范围 `all` / `none` / `self`；空串 = 全员不显示 |

默认值定义在 `EduConfigKeyEnum`（代码常量），库中无记录时返回默认值；保存时按类型校验。

生效范围：`student.no.rule`、`account.deduct.order`、`account.gift.deduct-last`、`attendance.absent.deduct`、`refund.max-days` 改动**仅对之后的业务生效**，存量数据不回算；对账批次记录当月生效配置快照。

## 4. 非功能指标（全部可测）

### 4.1 响应时间（P95，单租户 1 万学员 / 20 万课次 / 500 万点名）

| 接口 | 目标 | 上限 |
|---|---|---|
| 学员列表 `/edu/student/page` | 200ms | 300ms |
| 学员详情（含监护人+账户汇总） | 150ms | 250ms |
| 跟进时间轴 | 150ms | 250ms |
| 课表月视图 `/edu/lesson/calendar` | 250ms | 400ms |
| 点名页加载（30 人） | 150ms | 250ms |
| 批量点名提交（30 人） | 500ms | 1000ms |
| 课时流水分页 | 200ms | 300ms |
| 欠课时清单 `/edu/account/negative-page` | 200ms | 300ms |
| 今日冲突课次 `/edu/lesson/conflict-today` | 200ms | 300ms |
| 订单列表 | 200ms | 300ms |
| 对账生成（1 万账户） | 30s | 60s |
| 工作台概览 | 300ms | 500ms |
| 导出 2000 行 | 5s | 10s |

### 4.2 并发

| 场景 | 目标 |
|---|---|
| 单租户并发点名 | 50 并发无重复扣课、无死锁（账号冲突重试后成功） |
| 单租户并发收款 | 20 并发同一订单不超收 |
| 同一账户并发扣课 | 10 并发，最终余额 = 初始 − 10 |
| 多租户并发 | 50 租户 × 5 并发，互不影响 |

### 4.3 数据量

| 指标 | 目标 |
|---|---|
| 单租户学员 | 1 万（设计上限 5 万） |
| 单租户课次 | 20 万/年 |
| 单租户点名 | 500 万/年 |
| 单租户流水 | 500 万/年 |
| 单表总量告警线 | 1000 万行 |
| 单租户存储/年 | ≈1.5GB |
| 同库租户数 | ≤10（超过评估分库） |

### 4.4 可用性

| 指标 | 目标 |
|---|---|
| 点名接口可用性 | 99.9%（上课时段是关键路径） |
| 数据一致性 | 课时余额与流水之和 100% 一致（每日对账任务校验） |
| 备份 | 每日全备 + binlog，RPO ≤ 5 分钟，RTO ≤ 1 小时 |
| 升级 | 迁移脚本可重复执行，支持灰度（先单租户验证） |

### 4.5 安全

| 项 | 要求 |
|---|---|
| 越租户 | 0 例；每个接口集成测试覆盖 |
| 越权 | 无权限返回 403；每个权限点至少一个反向用例 |
| 敏感数据 | 身份证/手机号默认脱敏；日志不打印 |
| 幂等 | 订单/收款/退费/点名重复提交不产生重复数据 |
| SQL 注入 | 全用 MyBatis-Plus 参数绑定，禁止 `${}` 拼接 |

## 5. 定时任务

| 任务 | 表达式 | 作用 | 幂等 |
|---|---|---|---|
| `eduLessonExpireJob` | `0 0 2 * * ?` | 课时过期（写 type=6 流水） | 按账户状态幂等 |
| `eduStudentRecycleJob` | `0 30 2 * * ?` | 未跟进学员回收进公有池 | 按 last_track_time 幂等 |
| `eduTrialExpireJob` | `0 0 3 * * ?` | 过期试听置状态 2 | 按状态幂等 |
| `eduReconcileCheckJob` | `0 0 4 * * ?` | 每日抽检余额与流水一致性，不一致告警 | 只读 |

**全部任务必须显式遍历租户**（Quartz 线程无租户上下文），写法：

```java
tenantService.getTenantList().forEach(tenant ->
    TenantUtils.execute(tenant.getId(), () -> doJob()));
```

## 6. 监控与告警

| 指标 | 阈值 |
|---|---|
| 点名接口错误率 | >1% 持续 5 分钟告警 |
| 余额一致性检查失败 | 任意一条即告警 |
| 对账 diff_count > 0 | 告警 |
| 慢 SQL（>1s） | 记录并周报 |
| 定时任务失败 | 单次即告警 |

## 6. 这些数字怎么证明

本文只给目标值。压测环境、数据构造脚本、测量命令、并发正确性与备份恢复演练方法见
[`08-nfr-verification.md`](08-nfr-verification.md)。**未按该文验证过的数字，不得写进验收报告。**
