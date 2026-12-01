# 11 机构设置 · 需求（PRD）

## 1. 业务目标

教育设置：28 项租户配置，按 10 组展示，保存即生效（下一笔业务生效，不回算存量）。

## 2. 范围

- 教育设置：28 项租户配置，按 10 组展示，保存即生效（下一笔业务生效，不回算存量）。
- 员工管理：复用 system 用户/角色/菜单（不新建页面、不新建权限点）。
- 操作日志：复用 infra 操作日志（不新建页面）。
- 租户开通初始化清单：本轮只登记、不实现（D-14）。

## 3. 功能清单

| 编号 | 功能 | 对应验收 |
|---|---|---|
| FR-11-01 | 配置读取：28 项按 10 组返回，缺省值来自平台默认（`yudao.edu.*` 与代码常量）。 | AC-11-01 |
| FR-11-02 | 配置修改：校验取值范围，非法值返回 `EDU_PARAM_ERROR`；保存即生效，只影响之后发生的业务。 | AC-11-02 |
| FR-11-03 | 配置项不存在返回 `CONFIG_KEY_NOT_EXISTS`；不在白名单的键不可写。 | AC-11-03 |
| FR-11-04 | 导入日志：记录业务类型、文件名、总行数、成功/失败行数、失败明细（最多 500 条）。 | AC-11-04 |
| FR-11-06 | 节假日维护：按年份列出本机构登记的停课日期，可新增/修改/删除；同一租户同一日期唯一，重复保存返回 `HOLIDAY_DATE_DUPLICATE` 1_003_012_003；`type` 区分 1 法定节假日、2 机构自定义停课。排课计划 `exclude_holiday=1` 生成课次时跳过本表日期（`../05-schedule/prd.md` FR-05-11）。 | AC-11-06 |
| FR-11-05 | 租户开通初始化（本轮只登记）：5 个角色、角色-菜单授权、28 项配置由初始化接口写入，幂等不覆盖；菜单与字典为全局数据不复制。 | AC-11-05 |

## 4. 字段清单

### TBL-24 `edu_tenant_config`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `config_key` | `varchar(100)` | NO | `NULL` | 配置键 |
| `config_group` | `varchar(50)` | NO | `''` | 配置分组：机构设置 / 系统设置 |
| `value` | `varchar(500)` | NO | `NULL` | 配置值 |
| `remark` | `varchar(500)` | YES | `NULL` | 说明 |

### TBL-25 `edu_import_log`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `biz_type` | `varchar(50)` | NO | `NULL` | 业务类型：student/order/account |
| `file_name` | `varchar(255)` | YES | `NULL` | 文件名 |
| `file_url` | `varchar(512)` | YES | `NULL` | 文件地址 |
| `total_rows` | `int` | NO | `0` | 总行数 |
| `success_rows` | `int` | NO | `0` | 成功行数 |
| `fail_rows` | `int` | NO | `0` | 失败行数 |
| `fail_detail` | `text` | YES | `NULL` | 失败明细 JSON |
| `status` | `tinyint` | NO | `0` | 状态：0处理中 1成功 2部分失败 3失败 |
| `operator_id` | `bigint` | YES | `NULL` | 操作人 |

### TBL-29 `edu_holiday`

| 字段名 | 类型 | 可空 | 默认值 | 说明 |
|---|---|---|---|---|
| `id` | `bigint` | NO | `NULL` | 编号 |
| `holiday_date` | `date` | NO | `NULL` | 停课日期 |
| `name` | `varchar(32)` | NO | `NULL` | 名称（如 国庆节） |
| `type` | `tinyint` | NO | `2` | 类型：1 法定节假日 2 机构自定义停课 |
| `tenant_id` | `bigint` | NO | `0` | 租户编号 |

唯一键 `uk_tenant_date (tenant_id, holiday_date, deleted)`：同一租户同一天只允许一条停课记录。

## 5. 流程

```mermaid
flowchart LR
  A[管理员打开教育设置] --> B[读取 28 项配置]
  B --> C[修改某项]
  C --> D{取值合法?}
  D -- 否 --> E[EDU_PARAM_ERROR]
  D -- 是 --> F[写 edu_tenant_config]
  F --> G[下一笔业务生效]
```

## 6. 验收标准

| 编号 | 验收标准 |
|---|---|
| AC-11-01 | 教育设置页 10 组 28 项全部渲染，缺省值与本文档一致。 |
| AC-11-02 | 把 `student.recycle.days` 改为 0 保存返回 `EDU_PARAM_ERROR`（取值 1–365）。 |
| AC-11-03 | 写一个不存在的配置键返回 `CONFIG_KEY_NOT_EXISTS` 1_003_012_000。 |
| AC-11-04 | 导入 10 行、失败 2 行，`edu_import_log` 记录 total=10/success=8/fail=2，失败明细 2 条。 |
| AC-11-05 | 初始化接口连跑两次，第二次返回 skipped 计数且不覆盖已改配置。 |
| AC-11-06 | 新增 10-01「国庆节」`type=1` 成功；再次保存同日期返回 `HOLIDAY_DATE_DUPLICATE` 1_003_012_003；删除后列表不再返回该日；该租户覆盖 10-01 的排课计划 `exclude_holiday=1` 生成课次时跳过 10-01，`exclude_holiday=0` 时照常生成。 |

## 7. 状态机

本模块无独立状态机；引用模块的状态机在对应模块 `design.md` 第 3 节。

## 8. 待决项与说明

- 字典统一走全局 `system_dict_*`（D-15），本模块不再提供字典维护页面与接口。
- 租户开通初始化接口保留登记（`API-128` 初始化 / `API-129` 状态查询），实现排期见 D-14。

## 9. 租户开通初始化清单（本轮只登记，不实现）

口径：开通一个新租户（= 一个新校区）后，平台运营调用 `API-128 POST /edu/tenant/init` 一次完成下表事项；已存在的记录不覆盖，整体事务，失败回滚，返回六个计数。漏调的由每日 03:30 补偿任务补齐。

| # | 项 | 目标表 | 数量 | 幂等键 | 本轮状态 |
|---|---|---|---|---|---|
| 1 | 预置角色 | `system_role` | 5 个 | `(tenant_id, code)` | 登记 |
| 2 | 角色-菜单授权 | `system_role_menu` | 按角色矩阵 | `(role_id, menu_id)` | 登记 |
| 3 | 租户教育配置 | `edu_tenant_config` | 28 项 | `(tenant_id, config_key)` | 登记 |
| 4 | 字典类型 | `system_dict_type` | 0 项（全局共 8 类，不按租户复制） | — | M1 后取消 |
| 5 | 字典项 | `system_dict_data` | 0 项（全局共 54 项，不按租户复制） | — | M1 后取消 |
| 6 | 菜单 | `system_menu` | 0 项（全局 87 行，靠套餐裁剪） | — | M1 后取消 |
| 7 | 管理员账号 | `system_users` | 1 个 | 框架开通流程已有 | 不重复做 |

角色清单：

| 角色码 | 名称 | 权限范围 |
|---|---|---|
| `edu_principal` | 校长 | 全部权限 |
| `edu_consultant` | 顾问 | 销售中心 + 学员查询 |
| `edu_academic` | 教务 | 教务中心（除老师写权限） |
| `edu_teacher` | 老师 | 点名 + 课表查看 |
| `edu_finance` | 财务 | 财务中心 + 数据分析 |

初始化规则：

1. 已存在的角色、配置不覆盖（租户改过的值保留）；配置只补缺失键。
2. 全部写操作在 `TenantUtils.execute(tenantId, ...)` 内执行，否则会写进错误租户。
3. 整体一个事务；任一步失败回滚，不留半套数据。
4. 菜单与字典是全局数据，初始化**不再复制**；租户能看到哪些菜单由套餐 `menu_ids` 决定（本设计不改套餐）。
5. 初始化接口权限给平台超管，不进租户角色矩阵。

## 10. 教育设置 28 项配置（10 组，保存即生效）

页面按「机构设置 → 系统设置」两栏、10 组呈现；改配置只影响之后的业务，不回算存量。平台级配置（`yudao.edu.*`，11 项）见 `../cross/05-nfr.md` 第 5 节，租户不可改。

| 配置键 | 默认值 | 取值范围 | 说明 | 决策 | 分组 |
|---|---|---|---|---|---|
| `account.deduct.order` | `expire_first` | expire_first / enroll_first | 批次扣减顺序：先到期 / 先入账 | `D-04` | 扣课与账户 |
| `account.gift.deduct-last` | `true` | true / false | 赠课批次是否最后扣 | `D-04` | 扣课与账户 |
| `attendance.allow-negative` | `true` | true / false | 余额不足时是否允许扣成负数 | `D-05` | 扣课与账户 |
| `account.expire.auto` | `true` | true / false | 到期批次是否由每日任务自动作废 | `D-14` | 扣课与账户 |
| `student.pool.enabled` | `true` | true / false | 是否启用公有池 | `D-01` | 线索与公有池 |
| `student.recycle.days` | `15` | 1–365 | 无跟进多少天自动回收 | `D-01` | 线索与公有池 |
| `lesson.conflict.mode` | `all_warn` | all_warn / teacher_hard / all_hard | 排课冲突处理档位 | `D-09` | 排课与冲突 |
| `lesson.advance-days` | `30` | 1–90 | 可提前排课的天数上限 | `D-09` | 排课与冲突 |
| `class.default-capacity` | `20` | 1–500 | 新建班级默认容量 | `M11` | 班级容量 |
| `order.allow-partial-pay` | `true` | true / false | 是否允许部分收款 | `D-13` | 订单与收款 |
| `order.auto-create-account` | `true` | true / false | 收款后是否自动建账户与批次 | `D-16` | 订单与收款 |
| `order.sale-mode.strict` | `true` | true / false | 是否强制售卖形态互斥 | `D-17` | 订单与收款 |
| `refund.need-approve` | `false` | true / false | 退费是否需要二次确认 | `D-13` | 退费 |
| `refund.max-days` | `90` | 0–365，0=不限 | 成交后多少天内可退费 | `D-10` | 退费 |
| `refund.base` | `paid` | paid / receivable | 退费基数：实收 / 应收 | `D-10` | 退费 |
| `trial.remind.hours` | `24` | 1–72 | 试听前多少小时提醒 | `M12` | 试听提醒 |
| `reservation.enabled` | `false` | true / false | 是否启用约课；关闭后课次「开放约课」不生效 | `D-36` | 约课设置 |
| `reservation.cancel-before-hours` | `4` | 0–72，0=不限制 | 开课前多少小时可取消（0 = 不限制） | `D-36` | 约课设置 |
| `reservation.auto-join-lesson` | `true` | true / false | 预约成功即入课；false 则进待审核（需 edu:reservation:approve） | `D-36` | 约课设置 |
| `reservation.max-per-student-per-day` | `2` | 1–10 | 每名学员每天最多约几节 | `D-36` | 约课设置 |
| `reservation.remind-hours` | `24` | 0–72，0=不提醒 | 开课前多少小时提醒（0 = 不提醒） | `D-36` | 约课设置 |
| `reservation.no-show-deduct` | `true` | true / false | 爽约是否扣课（与 attendance.absent.deduct 取交集，两个都开才扣） | `D-36` | 约课设置 |
| `reservation.under-capacity-policy` | `1` | 1 / 2 / 3 | 人数不满：1 照常上课 2 自动取消并退课时 3 只提醒不取消 | `D-36` | 约课设置 |
| `reservation.under-capacity-check-hours` | `4` | 0–72 | 开课前多少小时做人数判定 | `D-36` | 约课设置 |
| `tutoring.min-students` | `1` | 1–3，1=约到就开 | 私教 1v2/1v3 时段最低开课人数 | `OP-12` | 私教设置 |
| `tutoring.hold-hours` | `2` | 0–72 | 未达最低人数时开课前多少小时做最终判定 | `OP-12` | 私教设置 |
| `tutoring.under-capacity-policy` | `` | 空=继承租户值；1 / 2 / 3 | 私教人数不满策略，覆盖 reservation.under-capacity-policy | `D-36` | 私教设置 |
| `dashboard.show-finance` | `edu_principal:all,edu_finance:all,edu_consultant:self` | 角色:范围，逗号分隔；范围 all/none/self；空=全员不显示 | 财务卡片可见范围 | `A3` | 工作台展示 |
