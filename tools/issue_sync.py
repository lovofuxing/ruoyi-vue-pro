"""Synchronize this repository's GitHub issues with .scratch/ Markdown files."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import uuid

ROOT = Path(__file__).resolve().parents[1]
REPO = "lovofuxing/ruoyi-vue-pro"
SCRATCH = ROOT / ".scratch"
CACHE = SCRATCH / ".sync"
HISTORY = "\n\n## Comments\n<!-- issue-sync:history -->\n"
NEW = "\n### New comment\n"
MARK = re.compile(r"\n\n<!-- issue-sync:([a-f0-9]{32}) -->\Z")
FIELDS = ("title", "body", "state", "labels")


def api(endpoint, method="GET", data=None, pages=False):
    cmd = ["gh", "api", "--hostname", "github.com", f"repos/{REPO}/{endpoint}"]
    if pages:
        cmd += ["--paginate", "--slurp"]
    if data is not None:
        cmd += ["--method", method, "--input", "-"]
    result = subprocess.run(cmd, text=True, capture_output=True, timeout=120,
                            input=json.dumps(data) if data is not None else None)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or f"gh api {endpoint} failed")
    result = json.loads(result.stdout)
    return [item for page in result for item in page] if pages else result


def ensure_labels():
    table = (ROOT / "docs/agents/triage-labels.md").read_text(encoding="utf-8")
    names = re.findall(r"^\| `[^`]+` \| `([^`]+)` \|", table, re.M)
    if len(names) != 5 or len(set(names)) != 5:
        raise ValueError("Check docs/agents/triage-labels.md")
    existing = {item["name"].casefold() for item in api("labels?per_page=100", pages=True)}
    for name, color in zip(names, ("fbca04", "d4c5f9", "0e8a16", "1d76db", "ffffff")):
        if name.casefold() not in existing:
            api("labels", "POST", {"name": name, "color": color})
            print("Created label", name)


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, mode="w", encoding="utf-8", delete=False) as f:
        f.write(text)
    os.replace(f.name, path)


def clean(body):
    return (body or "").replace("\r\n", "\n")


def fields(issue):
    return dict(title=issue["title"], state=issue["state"],
                body=MARK.sub("", clean(issue["body"])),
                labels=sorted(label["name"] for label in issue["labels"]))


def render(number, values, history="", comment=""):
    header = (f'# {values["title"]}\n\nIssue: {number}\nState: {values["state"]}\n'
              f'Labels: {json.dumps(values["labels"], ensure_ascii=False)}\n\n')
    return header + values["body"] + HISTORY + history + NEW + comment + "\n"


def parse(text):
    header = re.match(r"# ([^\n]+)\n\nIssue: (new|[1-9]\d*)\nState: (open|closed)\nLabels: (.+)\n\n", text)
    if not header:
        raise ValueError("Invalid task header (see docs/agents/issue-tracker.md)")
    title, number, state, raw = header.groups()
    labels = json.loads(raw)
    if not isinstance(labels, list) or not all(isinstance(v, str) and v.strip() for v in labels):
        raise ValueError("Labels must be a JSON array of names")
    body, sep, tail = text[header.end():].rpartition(HISTORY)
    if not sep:
        if number != "new":
            raise ValueError("Missing comment history")
        body, history, comment = tail.rstrip("\n"), "", ""
    else:
        history, delim, comment = tail.partition(NEW)
        if not delim:
            raise ValueError("Missing new comment section")
    return number, dict(title=title, state=state, labels=sorted(set(labels)), body=body), history, comment.strip()


def comments_for(number):
    return api(f"issues/{number}/comments?per_page=100", pages=True)


def history_of(comments):
    lines = []
    for item in comments:
        user = (item.get("user") or {}).get("login", "ghost")
        lines.append(f'> @{user} · {item["created_at"]} · {item["id"]}')
        lines.extend("> " + line for line in MARK.sub("", clean(item["body"])).split("\n"))
        lines.append("")
    return "\n".join(lines)


def merge(base, local, remote):
    result = remote.copy()
    conflicts = []
    for key in FIELDS:
        if local[key] == base[key]:
            continue
        if remote[key] not in (base[key], local[key]):
            conflicts.append(key)
        result[key] = local[key]
    if conflicts:
        raise ValueError("Conflict in " + ", ".join(conflicts))
    return result


def snapshot_path(path):
    return CACHE / path.relative_to(SCRATCH).with_suffix(".json")


def read_base(path):
    file = snapshot_path(path)
    return json.loads(file.read_text(encoding="utf-8")) if file.exists() else {}


def save(path, base):
    write(snapshot_path(path), json.dumps(base, ensure_ascii=False))


def token_for(path, base, key):
    # Persist before POST so retries can recognize a lost response.
    if key not in base:
        base[key] = uuid.uuid4().hex
    save(path, base)
    return f"\n\n<!-- issue-sync:{base[key]} -->"


def reconcile(path, issue, push):
    source = path.read_text(encoding="utf-8") if path.exists() else None
    base = read_base(path)
    if source is not None:
        number, local, history, comment = parse(source)
        if history != base.get("history", ""):
            raise ValueError("History is read-only. Append under '### New comment'.")
        if number == "new":
            if base.get("number"):
                raise ValueError("Cannot remove an existing issue number")
            if not issue:
                if not push:
                    return
                base["submitted"] = local
                marker = token_for(path, base, "creating")
                issue = api("issues", "POST", {"title": local["title"],
                            "body": local["body"] + marker, "labels": local["labels"]})
            base["fields"] = dict(base["submitted"], state="open")
        elif number != base.get("number") or not issue or str(issue["number"]) != number:
            raise ValueError("Issue number, path or local snapshot mismatch")
    else:
        comment = ""

    number = str(issue["number"])
    remote = fields(issue)
    comments = comments_for(number) if issue["comments"] or "posting" in base else []
    history = history_of(comments)
    merged = remote
    if source is not None:
        try:
            merged = merge(base["fields"], local, remote)
        except ValueError as error:
            copy = snapshot_path(path).with_suffix(".remote.md")
            write(copy, render(number, remote, history))
            raise ValueError(f"{error}. Remote copy: {copy}") from error

    changes = {k: v for k, v in merged.items() if v != remote[k]}
    if push and changes:
        current = api("issues/" + number)
        if fields(current) != remote:
            raise ValueError("Remote changed during sync. Retry.")
        if "body" in changes:
            match = MARK.search(clean(current["body"]))
            if match:
                changes["body"] += match.group()
        remote = fields(api("issues/" + number, "PATCH", changes))
        if remote != merged:
            raise ValueError("GitHub did not apply all changes. Check permissions and labels.")

    if comment and (push or "posting" in base):
        marker = token_for(path, base, "posting")
        sent = next((c for c in comments if clean(c["body"]).endswith(marker)), None)
        if sent is None and push:
            sent = api(f"issues/{number}/comments", "POST", {"body": comment + marker})
            comments.append(sent)
            history = history_of(comments)
        if sent:
            if clean(sent["body"]) != comment + marker:
                raise ValueError("Pending comment changed after submission. Check GitHub.")
            comment = ""
            base.pop("posting")
    if (path.read_text(encoding="utf-8") if path.exists() else None) != source:
        raise ValueError("File changed during sync. Retry.")
    content = render(number, merged, history, comment)
    if source != content:
        write(path, content)
    snapshot = dict(number=number, fields=remote, history=history)
    if "posting" in base and comment:
        snapshot["posting"] = base["posting"]
    save(path, snapshot)
    snapshot_path(path).with_suffix(".remote.md").unlink(missing_ok=True)
    print(f"#{number} {path.relative_to(ROOT)}")


def synchronize(push, selected):
    paths = set(SCRATCH.glob("*/issues/*.md")) | set(SCRATCH.glob("*/spec.md"))
    if selected - paths:
        raise ValueError("Expected existing .scratch/<feature>/issues/*.md or spec.md")
    bound, creating = {}, {}
    for path in paths:
        if path.resolve() != path or path.relative_to(SCRATCH).parts[0] == ".sync":
            raise ValueError(f"Invalid mirror path: {path}")
        base = read_base(path)
        if "number" in base:
            if base["number"] in bound:
                raise ValueError("Duplicate issue binding")
            bound[base["number"]] = path
        if "creating" in base:
            creating[base["creating"]] = path
    if push:
        ensure_labels()
    pending = {p: None for p in selected or paths}
    for issue in api("issues?state=all&per_page=100", pages=True):
        if "pull_request" in issue:
            continue
        number = str(issue["number"])
        path = bound.get(number)
        match = MARK.search(clean(issue["body"]))
        if path is None and match:
            path = creating.get(match[1])
        if path is None:
            path = SCRATCH / "github" / "issues" / f"{number}.md"
            if path.exists():
                raise ValueError(f"Unbound path already exists: {path}")
        if not selected or path in selected:
            if pending.get(path):
                raise ValueError(f"Multiple remote matches for {path}")
            pending[path] = issue
    failed = False
    for path, issue in sorted(pending.items()):
        try:
            if path.resolve() != path:
                raise ValueError("Symlink in mirror path")
            reconcile(path, issue, push)
        except ValueError as error:
            print(f"{path}: {error}", file=sys.stderr)
            failed = True
    return int(failed)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["pull", "sync", "labels"])
    parser.add_argument("files", nargs="*", type=Path, help="Limit sync to these task files")
    args = parser.parse_args()
    if args.files and args.action != "sync":
        parser.error("Only sync accepts file arguments")
    origin = subprocess.check_output(["git", "-C", str(ROOT), "remote", "get-url", "origin"],
                                     text=True).strip().removesuffix(".git")
    if origin not in ("git@github.com:" + REPO, "https://github.com/" + REPO,
                      "ssh://git@github.com/" + REPO):
        raise ValueError(f"Expected origin to point to {REPO}")
    if args.action == "labels":
        ensure_labels()
        return 0
    if CACHE.resolve() != CACHE:
        raise ValueError("Symlink in cache path")
    CACHE.mkdir(parents=True, exist_ok=True)
    with (CACHE / "lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        return synchronize(args.action == "sync", {p.resolve() for p in args.files})


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, subprocess.SubprocessError, ValueError, RuntimeError) as error:
        sys.exit(f"Sync failed: {error}")
