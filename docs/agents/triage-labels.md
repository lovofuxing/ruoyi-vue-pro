# 任务分类

在 GitHub 和本地任务的 `Labels` 数组中使用相同的标签。根据第一列查找实际标签。调整分类时替换原有分类标签，保留其他标签。

| 角色 | 仓库标签 | 含义 |
| --- | --- | --- |
| `needs-triage` | `needs-triage` | 等待维护者评估 |
| `needs-info` | `needs-info` | 等待提报人补充信息 |
| `ready-for-agent` | `ready-for-agent` | 需求明确，Agent 可独立实现 |
| `ready-for-human` | `ready-for-human` | 需要人工实现 |
| `wontfix` | `wontfix` | 决定不予处理 |

任务是否关闭由 `State` 单独记录。运行 `python3 tools/issue_sync.py labels` 可补齐缺失的仓库标签。
