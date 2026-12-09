# W5 开发线冒烟说明（factory 9001）

> factory 9001 冒烟测试卡产物：验证开发线「取卡 → worktree → 写文件 → 提交 → 推分支 → draft PR → REVIEW」全链路。
> 措辞以 `factory/README.md` §「开发线（W5）」与 `factory/roles/开发.md` 为准；本文件为纯文档，不改任何业务代码。

## 1. W5 是干什么的

- W5 是工厂的开发线（每 240 分钟一轮）：取状态「待开发」的卡，在 git worktree 里干活，产出 draft PR，然后停在「开发待确认」等人拍板。
- 线内步骤：开工（`dev-worktree.cjs` 建/复用 worktree、写 PLAN）→ 编码 + 自测（`mvn -q -pl <模块> -am -DskipTests compile` / `pnpm --filter <包> typecheck`）→ `ocr review` 独立审查 → `dev-push.cjs` 推分支开 draft PR → 写开发 REVIEW。
- 红线：只在 worktree 里干活、只开 draft PR；合并与部署永远由人拍板。不在主工作区（`ruoyi-vue-pro/`、`yudao-ui-admin-vben/`）直接改代码或切分支，不改卡片状态、不动 `factory/working/CURRENT`。

## 2. worktree 与分支命名规则

- 后端（`ruoyi-vue-pro/`，基线 `origin/master-jdk25`）：worktree `.worktrees/<卡号>-backend`，分支 `factory/<卡号>`。
- 前端（`yudao-ui-admin-vben/`，基线 `origin/master`）：worktree `.worktrees/<卡号>-ui`，分支 `factory/<卡号>-ui`。
- 开哪个仓库由卡片 `- 仓库:` 字段决定（`后端` 缺省 / `前端` / `两者`）；统一用 `node factory/tools/dev-worktree.cjs` 建/复用，不手工另建。
- 本卡实例：`.worktrees/9001-backend` + 分支 `factory/9001`。小步提交，提交信息带 `factory <卡号>`；回滚用 `git worktree remove .worktrees/<卡号>-backend`，PR 用 `gh pr close`。

## 3. 开发 REVIEW 放在哪

- 路径：`factory/reviews/<卡号>-开发.md`，本卡即 `factory/reviews/9001-开发.md`。
- 它在工厂根目录（本机 `/Users/fuxingchen/Documents/gitub/yudao/factory/reviews/`），**不在代码仓库 worktree 里**，不随分支提交、不进 PR。
- 内容：改了什么 / 验证结果（哪些跑了、哪些没跑及原因）/ ≤3 条待拍板。收尾节点跑 `close-card.cjs --status 待发布 --review 开发`：还有待拍板 → 停「开发待确认」，人在控制台确认后才进「待发布」。

## 命令示例（本卡实际路径）

```bash
# 在工厂根目录（/Users/fuxingchen/Documents/gitub/yudao）执行
node factory/tools/dev-worktree.cjs     # 开工：建/复用 .worktrees/9001-backend（factory/9001）
cd .worktrees/9001-backend
git add docs/dev-notes/W5-SMOKE.md
git -c user.name=factory -c user.email=factory@local \
  commit -m "docs(dev): 新增 W5 开发线冒烟说明（factory 9001）"
cd ../..
node factory/tools/dev-push.cjs         # 推分支 + gh pr create --draft（由后续提 PR 节点执行）
```
