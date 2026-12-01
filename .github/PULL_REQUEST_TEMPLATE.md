<!--
顶部两行是票↔PR 的唯一锚点，必须保留并把占位符换成真实值。
票 uuid 用 `multica issue get <ALTA-N> --output json` 的 id 字段取。
六节一节不许空；某节确实不适用写「N/A + 理由」。
一律开 Ready for review，禁开 Draft。目标分支：后端 master-jdk25 / 前端 master。
-->

Originating Multica issue: [ALTA-N](mention://issue/<票uuid>)
Original author: [@你的名字](mention://agent/<你的agent-uuid>)

## Summary
<!-- 合并后用户/接口可见的状态变化。一到三句。不写实现细节、不列文件名。 -->

## Why
<!-- 为什么要改：用户痛点或业务约束。必须引票号。 -->

## Approach
<!-- 触及哪些模块（目录级）；关键设计选择与否掉的方案及原因；本次不做、留给后续票的项。 -->

## How I Tested
<!-- 没有证据 = 首读即拒。
前端：### Before / ### After 截图 + 手测步骤编号 + 浏览器与版本
后端：端到端用例表，每条引 file:line + 测试输出原文；新接口给 curl
任何改动：测试命令 → 结果；lint / typecheck / build 命令与结果 -->

## Rollback Plan
<!-- git revert <sha> / 关配置开关 / 回滚 SQL（附语句）。写「无」须说明为什么不需要。 -->

## Out of Scope
<!-- 明确不做的事，防审查者按想象扩范围。 -->
