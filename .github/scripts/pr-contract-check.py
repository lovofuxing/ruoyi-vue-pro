#!/usr/bin/env python3
"""PR 契约检查：GitHub Issue 引用 + 六节正文 + 目标分支 + 非 Draft。
退出码 0=通过，1=不合规。仅用标准库。
"""
import argparse
import json
import os
import re
import subprocess
import sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--verify-issue", action="store_true", help="通过 GitHub CLI 确认引用的 Issue 存在")
args = parser.parse_args()

BODY = os.environ.get("PR_BODY") or ""
DRAFT = (os.environ.get("PR_DRAFT") or "").strip().lower() == "true"
BASE_REF = (os.environ.get("BASE_REF") or "").strip()
ALLOWED_BASE = (os.environ.get("ALLOWED_BASE") or "").strip()

REQUIRED = ["Summary", "Why", "Approach", "How I Tested", "Rollback Plan", "Out of Scope"]
errors = []

# 首个可见行指定一个主任务。其余相关任务可在正文中引用。
VISIBLE = re.sub(r"<!--.*?-->", "", BODY, flags=re.S)
ANCHOR_LINE = next((line.strip() for line in VISIBLE.splitlines() if line.strip()), "")
REPO = r"[a-z0-9][a-z0-9-]*/[a-z0-9_.-]+"
ISSUE_REF = re.compile(
    r"(?:refs|close[sd]?|fix(?:es|ed)?|resolve[sd]?)[ \t]+"
    rf"(?:(?P<repo>{REPO})?#|https://github\.com/(?P<url_repo>{REPO})/issues/)"
    r"(?P<number>[1-9][0-9]*)",
    re.IGNORECASE | re.ASCII,
)


def verify_issue(repo, number):
    if not repo:
        return "校验本仓库的 Issue 时需要设置 GITHUB_REPOSITORY。"
    try:
        result = subprocess.run(
            ["gh", "api", "--hostname", "github.com", f"repos/{repo}/issues/{number}"],
            capture_output=True, text=True, timeout=30,
        )
        if result.returncode:
            return f"无法读取 {repo}#{number}，请检查任务是否存在、读取权限和 GitHub 连接。"
        issue = json.loads(result.stdout)
    except (OSError, subprocess.TimeoutExpired, ValueError):
        return "无法完成 GitHub Issue 校验，请检查 GitHub CLI 和网络后重试。"
    # GitHub 的 Issues API 也会返回同编号的拉取请求。
    if not isinstance(issue, dict) or str(issue.get("number")) != number:
        return "GitHub 返回的 Issue 与引用的编号不一致，请核对任务链接。"
    if "pull_request" in issue:
        return f"{repo}#{number} 是 PR，请改为关联 GitHub Issue。"
    return None


def clean(text: str) -> str:
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    text = re.sub(r"^##\s+.*$", "", text, flags=re.M)
    return text.strip()


if DRAFT:
    errors.append("禁开 Draft：请 `gh pr ready <N>` 后再推")

if ALLOWED_BASE and BASE_REF != ALLOWED_BASE:
    errors.append(f"目标分支必须是 `{ALLOWED_BASE}`，当前是 `{BASE_REF}`")

ref = ISSUE_REF.fullmatch(ANCHOR_LINE)
if not ref:
    errors.append("正文首个可见行请填写 GitHub Issue 引用，例如 `Refs #123` 或 `Closes owner/repo#123`。")
elif args.verify_issue:
    repository = ref["repo"] or ref["url_repo"] or os.environ.get("GITHUB_REPOSITORY")
    error = verify_issue(repository, ref["number"])
    if error:
        errors.append(error)

found = []
for name in REQUIRED:
    m = re.search(rf"^##\s+{re.escape(name)}\s*$", BODY, re.M)
    if not m:
        errors.append(f"缺少小节：`## {name}`")
    else:
        found.append((name, m.start()))

# found 按 REQUIRED 顺序追加，判乱序/切片必须改用标题在正文中的实际位置
ordered = sorted(found, key=lambda item: item[1])

if len(found) == len(REQUIRED) and [n for n, _ in ordered] != REQUIRED:
    errors.append("六节顺序不对，应为：" + " → ".join(REQUIRED))

sections = {}
for i, (name, pos) in enumerate(ordered):
    end = ordered[i + 1][1] if i + 1 < len(ordered) else len(BODY)
    sections[name] = BODY[pos:end]

for name, _ in found:
    if len(clean(sections[name])) < 4:
        errors.append(f"小节为空或过短：`## {name}`（不适用请写 N/A + 理由）")

how = sections.get("How I Tested")
if how is not None:
    c = clean(how)
    evidence = (
        re.search(r"`[^`\n]+`", c)
        or re.search(r"!\[[^\]]*\]\(", c)
        or re.search(r"https?://", c)
        or re.search(r"^\s*(\$|>|➜)", c, re.M)
    )
    if not evidence:
        errors.append("`## How I Tested` 缺证据：需含命令（反引号）、截图或链接，不能只写「已测试」")

if errors:
    print(f"::error::PR 契约不通过，共 {len(errors)} 项")
    for e in errors:
        print(f"::error::{e}")
    print("\n### PR 契约不通过\n")
    for e in errors:
        print(f"- {e}")
    sys.exit(1)

print("PR 契约通过，GitHub Issue 引用、六节正文、目标分支和 PR 状态符合要求。")
