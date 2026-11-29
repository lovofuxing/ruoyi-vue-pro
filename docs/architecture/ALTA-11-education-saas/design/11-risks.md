# 11 · 风险登记表（`RISK-01` – `RISK-12`）

编号连续不跳号，`RISK-xx` 是全仓唯一引用方式；实现子票、发布单、验收报告提到风险时只引编号。
每一项都写「触发条件 / 影响 / 缓解动作 / 验证方式」四段，缓解动作必须落到文件名、配置键或命令，不接受「注意一下」。

## RISK-01 私有 preview BOM 拉不到，构建直接失败

- 触发条件：`yudao-dependencies/pom.xml:857,864` 依赖 `cn.iocoder.spring-ai:*` 私有 preview 包，公共镜像（aliyun / npmmirror）没有这份构件。
- 影响：`mvn -DskipTests clean package` 在干净环境失败，整个实现阶段无法开始；受影响范围是新模块与全部后端票。
- 缓解动作：实现第 1 张子票的第一条验收命令固定为 `mvn -DskipTests clean package`；失败则把 `~/.m2/settings.xml` 的仓库地址与报错原文贴回票内，由 Mika 决定是否改为本地 `install:install-file` 离线安装或去掉该依赖。
- 验证方式：在无本地 `~/.m2` 缓存的环境跑一次全量构建，记录耗时与结果。

## RISK-02 菜单种子死链导致超管白屏

- 触发条件：`sql/mysql/ruoyi-vue-pro.sql` 的 `system_menu` 种子有 696 个 `component`，其中 311 个在前端仓库没有对应 `.vue` 文件（eam 194 / cms 44 / Error 30 / ai 系列 34 等）。
- 影响：超管登录后点进停用模块入口即白屏；本项目新增的 `/edu` 菜单若 `component` 写错，同样白屏且难定位。
- 缓解动作：本期不动上游种子（`sql/mysql/ruoyi-vue-pro.sql` 属禁改区），教育菜单单独用 `V2__edu_menu_seed.sql` 落库；教育菜单的每个 `component` 必须与前端 `apps/web-antd/src/views/edu/**` 实际文件路径逐字一致，验收时逐个点开 16 个可见菜单。
- 验证方式：`requirements/06-acceptance-matrix.md` 的 I 组用例（菜单可点开）+ 前端 `pnpm check:type`。

## RISK-03 后端 CI 跳过测试，绿灯只代表能编译

- 触发条件：`.github/workflows/maven.yml:40` 使用 `-Dmaven.test.skip=true`。
- 影响：合并进 `master-jdk25` 的代码没有任何自动化测试背书；课消、退费等资金相关逻辑一旦错，只能靠人工发现。
- 缓解动作：实现子票的验收命令必须包含 `mvn -pl yudao-module-edu test`（本地跑，不依赖 CI）；每张涉及课消/退费的票至少 1 条失败场景单测，并在评论里贴输出原文。
- 验证方式：抽查最近 3 张实现票的评论，`mvn ... test` 输出存在且 `Tests run` 行非 0。

## RISK-04 同步导入超过 60 秒，请求超时

- 触发条件：`D-14` 选了同步导入，单次上限 5000 行；若每行校验含 2 次以上查询，5000 行在 2C4G 环境会超过网关 60 秒超时。
- 影响：用户看到超时但数据可能已部分入库，产生「导入一半」的脏数据认知。
- 缓解动作：导入在单事务内执行，超时回滚不留半套；实现时先按 `08-nfr-verification.md` 的构造量实测 5000 行耗时，超过 60 秒则在实现票内改为异步（新增 `edu_import_log.status=0 处理中` 轮询），不改设计。
- 验证方式：`requirements/06-acceptance-matrix.md` G 组导入用例 + 实测耗时记录贴票。

## RISK-05 同一点名重复扣课

- 触发条件：老师在两个终端同时提交点名，或网络重试导致同一请求到达两次。
- 影响：学员课时被多扣，直接引发退费纠纷，属于资金类事故。
- 缓解动作：库层唯一键 `uk_tenant_active_attendance_type(tenant_id, active_attendance_id, type)`（生成列方案见 `10-table-spec.md` §0.1）+ 账户 `version` 乐观锁（`D-11`）+ `CONSUME_DUPLICATE` 1_003_010_003 兜底。
- 验证方式：`08-nfr-verification.md` 并发用例 C1（同一 `attendanceId` 20 并发只产生 1 条有效 `type=1` 流水）。

## RISK-06 新表漏继承 `TenantBaseDO`，静默失去租户隔离

- 触发条件：新 DO `extends BaseDO` 而不是 `TenantBaseDO`，且没有 `@TenantIgnore` 标记；`ignore-tables` 为空，拦截器不会兜底。
- 影响：A 校数据出现在 B 校列表，属于数据泄露级事故，且编译期无任何提示。
- 缓解动作：`10-table-spec.md` 每张表都写明 `tenant_id` 与「无校区字段」；实现票的代码审查项固定包含「DO 基类是否为 `TenantBaseDO`」；反面教材 `SmsCodeDO` 写进审查清单。
- 验证方式：`08-nfr-verification.md` 并发用例 C4（跨租户请求返回不存在）+ 代码检索 `grep -rn "extends BaseDO" yudao-module-edu/` 结果为空。

## RISK-07 套餐到期未拦截，客户欠费继续使用

- 触发条件：`D-18` 的只读拦截依赖新增过滤逻辑，框架现有 `TenantServiceImpl` 没有到期校验。
- 影响：到期租户继续写业务数据，商务失去谈判杠杆；若事后回滚数据，会产生对账差异。
- 缓解动作：平台配置 `yudao.edu.tenant-expire-grace-days=7`（`05-config-and-nfr.md` §2）；第 8 天起 `POST/PUT/DELETE` 返回 `TENANT_EXPIRED_READONLY` 1_003_000_005，`GET` 与导出放行；拦截在 `yudao-module-edu` 内实现，不改框架。
- 验证方式：构造一个 `expire_time` 为 8 天前的租户，调用任写接口断言 403 + 该错误码；调用 `/edu/student/page` 断言 200。

## RISK-08 字典复制失败，新租户下拉全空

- 触发条件：`EduTenantInitService` 第 4 步（8 类型 + 54 项）异常，或初始化在错误租户上下文执行。
- 影响：新机构开通后来源/年级/科目等下拉为空，无法建档，等于不可用。
- 缓解动作：初始化整体事务，失败回滚（验收 P6）；必须 `TenantUtils.execute(tenantId, ...)` 内执行；`POST /edu/tenant/init` 可重复调用补齐（清单见 `07-tenant-provisioning.md` §6）。
- 验证方式：`07-tenant-provisioning.md` P1–P5 五条断言。

## RISK-09 同名配置双份，改一处不生效

- 触发条件：`student.recycle.days` 同时存在于平台级 `yudao.edu.student-recycle-days`（默认 15）与租户级 `edu_tenant_config`（默认 15）。
- 影响：运维改 `application.yaml` 后租户无变化，误判为 Bug；反之租户改了却被平台值覆盖。
- 缓解动作：优先级写死「租户配置 > 平台默认」，库中无记录时才读平台值（`05-config-and-nfr.md` §3）；【教育设置】页对该键显示当前生效值来源。
- 验证方式：租户配置写 7、平台写 15，断言回收任务按 7 天执行；删除租户记录后断言回到 15。

## RISK-10 退费金额口径争议

- 触发条件：赠课、折扣、部分收款、已退过一次的订单同时存在。
- 影响：退多退少都直接是钱；口径不清会导致客诉与财务对不上账。
- 缓解动作：公式写死 `应退 = min(申请金额, 可退课时 × 单价, 已收 − 已退)`，赠课不退，单价 = 明细实付 / 购买课时（`D-10`）；`POST /edu/refund/preview`（API-097）先试算再提交，页面必须展示三项取值的计算过程。
- 验证方式：`requirements/06-acceptance-matrix.md` F 组退费用例 + 手工构造「赠课 + 折扣 + 已部分退」三张单核对。

## RISK-11 对账与课消流水查询在大租户变慢

- 触发条件：单租户 500 万条 `edu_attendance` / `edu_lesson_consume`，对账按月生成快照。
- 影响：对账页打不开，财务每月无法结账。
- 缓解动作：`design/02-data-model.md` §3 的 `idx_tenant_account_time(tenant_id, student_course_id, create_time)` 等复合索引必须全部建齐；对账按 `reconcile-batch-size=500` 分批；`08-nfr-verification.md` S2 场景给出 P95 上限 500ms。
- 验证方式：按 `08-nfr-verification.md` 构造量跑 k6 S2/S3，并用 `EXPLAIN` 确认命中 `idx_tenant_account_time`。

## RISK-12 菜单写入但未授权，机构看不到入口

- 触发条件：`V2__edu_menu_seed.sql` 只写全局 `system_menu`；租户能否看见由 `system_tenant_package.menu_ids` 决定，改套餐会重写该套餐下所有租户的 `TENANT_ADMIN` 菜单（`TenantPackageServiceImpl.java:63-65`）。
- 影响：菜单落库了但机构登录后侧边栏没有「教育管理」，被判定为功能没做。
- 缓解动作：菜单授权走套餐 `menu_ids` 追加，禁止直接改 `system_role_menu`；上线前对每个在售套餐执行一次「追加 73 个教育菜单 id」的可重复脚本（实现子票产出），并在发布单第 6 项核对。
- 验证方式：用两个不同套餐的租户登录，确认可见菜单与套餐一致，且互不影响。
