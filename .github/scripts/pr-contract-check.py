#!/usr/bin/env python3
"""PR 契约检查：票号锚点 + 六节正文 + 目标分支 + 非 Draft。
退出码 0=通过，1=不合规。仅用标准库。
"""
import os
import re
import sys

BODY = os.environ.get("PR_BODY") or ""
DRAFT = (os.environ.get("PR_DRAFT") or "").strip().lower() == "true"
BASE_REF = (os.environ.get("BASE_REF") or "").strip()
ALLOWED_BASE = (os.environ.get("ALLOWED_BASE") or "").strip()

REQUIRED = ["Summary", "Why", "Approach", "How I Tested", "Rollback Plan", "Out of Scope"]
errors = []

# 路由头必须是读者可见的前两行：先去掉 HTML 注释，再看前两条非空行
VISIBLE = re.sub(r"<!--.*?-->", "", BODY, flags=re.S)
LINES = [ln.strip() for ln in VISIBLE.splitlines() if ln.strip()]
ANCHOR_LINE = LINES[0] if LINES else ""
AUTHOR_LINE = LINES[1] if len(LINES) > 1 else ""


def clean(text: str) -> str:
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    text = re.sub(r"^##\s+.*$", "", text, flags=re.M)
    return text.strip()


if DRAFT:
    errors.append("禁开 Draft：请 `gh pr ready <N>` 后再推")

if ALLOWED_BASE and BASE_REF != ALLOWED_BASE:
    errors.append(f"目标分支必须是 `{ALLOWED_BASE}`，当前是 `{BASE_REF}`")

if not re.search(r"^Originating Multica issue:.*\(mention://issue/[0-9a-fA-F-]{36}\)", ANCHOR_LINE):
    errors.append("缺少票号锚点行（须为正文第一行）：`Originating Multica issue: [ALTA-N](mention://issue/<36位uuid>)`")

if not re.search(r"^Original author:.*\(mention://agent/[0-9a-fA-F-]{36}\)", AUTHOR_LINE):
    errors.append("缺少原作者行（须为正文第二行）：`Original author: [@名字](mention://agent/<36位uuid>)`")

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

print("PR 契约通过：锚点 + 六节 + 分支 + 非 Draft 全部合规")
