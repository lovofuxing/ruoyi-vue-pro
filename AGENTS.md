## Agent skills

### Issue tracker

GitHub Issues 与本地 Markdown 双向同步。处理任务前执行 `python3 tools/issue_sync.py pull`，完成后按 [任务跟踪约定](docs/agents/issue-tracker.md) 对本次任务文件执行 `sync`。离线时保留本地修改并说明尚未同步。遇到冲突先核对两边内容。

### Triage labels

使用五个默认分类标签，含义和用法见 [任务分类](docs/agents/triage-labels.md)。

### Domain docs

采用多领域模式（multi-context）。探索代码前按 [领域文档约定](docs/agents/domain.md) 读取相关术语表和架构决策记录。

### 中文输出

使用简体中文交流时，表达应自然、直接。普通叙述使用完整中文；专用概念首次出现时可附英文，后文沿用一致的中文称呼。产品名、命令、代码标识符和配置值保持原样。提问、任务和状态汇报应清楚说明实际行动与结果，不逐字直译英文，不堆砌术语。涉及状态、条件和操作时，保持含义准确。
