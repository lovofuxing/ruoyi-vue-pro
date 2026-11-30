# 风险登记（RISK-01 – RISK-15）

| 编号 | 风险 | 触发条件 | 影响 | 缓解 | 验证 |
|---|---|---|---|---|---|
| `RISK-01` | 私有 preview BOM 拉不到 | `yudao-dependencies/pom.xml:857,864` 的 `cn.iocoder.spring-ai:*` 在公共镜像缺失，首次构建失败 | 全部开发阻塞 | 构建前先跑 `mvn -DskipTests clean package` 验证；失败则临时注释两个依赖坐标（需单独开票） | `mvn -DskipTests clean package` 成功 |
| `RISK-02` | 上游菜单死链白屏 | `sql/mysql/ruoyi-vue-pro.sql` 种子有 311 个 component 无对应前端文件 | 超管登录点进停用模块白屏 | 教育菜单走独立种子，不改上游种子；死链清理单独开票 | 登录后遍历一级菜单无白屏 |
| `RISK-03` | 后端 CI 跳过测试 | `.github/workflows/maven.yml:40` 使用 `-Dmaven.test.skip=true` | CI 绿不代表测试通过 | 合并前本地跑 `mvn -pl yudao-module-edu test`，把输出贴到 PR | 本地测试输出附在 PR |
| `RISK-04` | 同步导入超时 | 单次导入超过 500 行 | 请求超时、事务长时间占用 | 接口限制 500 行，超出返回 `EDU_PARAM_ERROR`；异步导入排 P1 | 导入 501 行返回参数错误 |
| `RISK-05` | 重复扣课 | 同一点名重复提交或并发扣课 | 余额多扣、对账差异 | `uk_tenant_active_lesson_student_type` 唯一键 + 乐观锁重试 + `CONSUME_DUPLICATE` | 20 并发只产生 1 条有效流水 |
| `RISK-06` | 新 DO 漏继承 `TenantBaseDO` | 新建表或 DO 时漏掉租户基类 | 跨租户数据泄漏 | 每张新表在 `design.md` 标注「继承 `TenantBaseDO`」；评审逐表核对 | 代码评审检查 DO 继承 |
| `RISK-07` | 套餐到期未拦截 | 平台未下发 `yudao.edu.tenant-expire-grace-days` | 到期后仍可写 | 拦截逻辑读平台配置，缺省 7 天；写接口统一在拦截器返回 `TENANT_EXPIRED_READONLY` | 到期第 8 天写接口返回 1_003_000_005 |
| `RISK-08` | 账户重构数据迁移 | 旧「一订单一账户」数据迁到「student+course 唯一 + 批次」 | 迁移后余额对不上 | 迁移脚本按 `(student_id, course_id, teacher_id)` 聚合生成账户（班课 `teacher_id=0`）、把原账户转成批次，跑完后用对账批次校验总额 | 迁移前后余额总额相等 |
| `RISK-09` | 菜单重排导致授权失效 | M8 重排菜单 id 与权限点 | 既有角色菜单丢失 | 教育菜单是新增种子，不覆盖上游菜单；角色授权由初始化接口按新权限点写入 | 初始化后 5 个预置角色菜单齐全 |
| `RISK-10` | 退费口径争议 | 家长按应收、机构按实收 | 退费金额争议 | 统一按 `refund.base=paid`（实收）计算，公式写入 PRD 与退费单打印模板 | 退费预览金额与公式一致 |
| `RISK-11` | 大流水对账慢 | `edu_lesson_consume` 超过 500 万行 | 对账生成超过 5 分钟 | `idx_tenant_account_time` 覆盖查询；快照按 500 条批量写；必要时按月分区（P1） | 500 万行对账 P95 ≤ 60s |
| `RISK-12` | 改套餐重写所有租户菜单 | `TenantPackageServiceImpl.java:63-65` | 改套餐影响同套餐全部租户 | 教育菜单按套餐勾选，不在线改套餐；改套餐走发布流程 | 改套餐后抽查 2 个租户菜单 |
| `RISK-13` | 私教课模型返工 | 实现与 D-22/D-27 定案不一致（如按 1 人班或按时长折算） | 返工 03/05/09 三个模块 | 实现前逐条核对 D-22/D-27；评审以决策表为准 | 检查实现票与评审记录是否引用 D-22/D-27 |
| `RISK-14` | 班级教学参数覆盖口径误用 | `deduct_lessons` 填 0 被理解成「扣 0 课时」 | 点名不扣课、账户余额虚高 | 0 一律解释为「回退课程默认值」，保存时拒绝负数并在表单提示；AC-04-10 覆盖 0 与 2 两种取值 | 构造 `deduct_lessons=0` 与 `=2` 两个班级，各点一次名核对扣课数 |
| `RISK-15` | B 段开关被误关 | `order.sale-mode.strict=false` | 混搭账户重新出现 | 默认 true；关闭需在变更单里写明理由 | 配置为 true 时混搭返回 1_003_008_003 |
