"""Run with python3 -B -m unittest discover -s tools. No network access."""
import copy
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import issue_sync as sync


class SyncTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        scratch = Path(temp.name).resolve() / ".scratch"
        stub = patch.multiple(sync, SCRATCH=scratch, CACHE=scratch / ".sync",
                              ROOT=scratch.parent, api=self.api, ensure_labels=lambda: None)
        stub.start()
        self.addCleanup(stub.stop)
        self.path = scratch / "login/issues/01-login.md"
        self.issue = dict(number=9, title="Login", body="Text", state="open",
                          labels=[{"name": "needs-triage"}], comments=0)
        self.issues = [self.issue, dict(number=10, pull_request={})]
        self.comments = []
        self.lose_response = False

    def api(self, endpoint, method="GET", data=None, pages=False):
        if endpoint == "issues?state=all&per_page=100":
            return copy.deepcopy(self.issues)
        if endpoint == "issues/9/comments?per_page=100":
            return copy.deepcopy(self.comments)
        if method == "GET":
            self.assertEqual(endpoint, "issues/9")
            return copy.deepcopy(self.issue)
        if endpoint == "issues/9/comments":
            result = dict(id=len(self.comments), user={"login": "dev"}, created_at="now", **data)
            self.comments.append(result)
            self.issue["comments"] += 1
        else:
            if method == "POST":
                self.assertEqual(endpoint, "issues")
                self.issues.append(self.issue)
            else:
                self.assertEqual((method, endpoint), ("PATCH", "issues/9"))
            if "labels" in data:
                data["labels"] = [{"name": name} for name in data["labels"]]
            self.issue.update(data)
            result = self.issue
        if self.lose_response:
            self.lose_response = False
            raise RuntimeError("response lost")
        return copy.deepcopy(result)

    def test_pull_merge_and_push(self):
        self.assertEqual(sync.synchronize(False, set()), 0)
        path = sync.SCRATCH / "github/issues/9.md"
        self.assertEqual(list(sync.SCRATCH.rglob("*.md")), [path])
        sync.write(path, path.read_text().replace("Text", "Local").replace("open", "closed"))
        self.issue.update(title="Remote", labels=[{"name": "needs-info"}])
        self.assertEqual(sync.synchronize(False, set()), 0)
        self.assertEqual(self.issue["body"], "Text")
        self.assertIn("Remote", path.read_text())
        self.assertIn("needs-info", path.read_text())
        self.assertEqual(sync.synchronize(True, {path}), 0)
        self.assertEqual((self.issue["body"], self.issue["state"]), ("Local", "closed"))

    def test_conflict_preserves_both(self):
        sync.synchronize(False, set())
        path = sync.SCRATCH / "github/issues/9.md"
        local = path.read_text().replace("Login", "A")
        sync.write(path, local)
        self.issue["title"] = "B"
        self.assertEqual(sync.synchronize(True, set()), 1)
        self.assertEqual(path.read_text(), local)
        self.assertEqual(self.issue["title"], "B")
        self.assertIn("# B", sync.snapshot_path(path).with_suffix(".remote.md").read_text())

    def test_scoped_creation_and_retry(self):
        self.issues.clear()
        draft = "# Login\n\nIssue: new\nState: open\nLabels: []\n\nText\n"
        sync.write(self.path, draft)
        other = sync.SCRATCH / "other/spec.md"
        sync.write(other, draft)
        self.lose_response = True
        with self.assertRaises(RuntimeError):
            sync.synchronize(True, {self.path})
        sync.write(self.path, draft.replace("Text", "Updated"))
        self.assertEqual(sync.synchronize(True, {self.path}), 0)
        self.assertIn("Issue: 9", self.path.read_text())
        self.assertEqual(len(self.issues), 1)
        self.assertEqual(sync.fields(self.issue)["body"], "Updated")
        self.assertEqual(other.read_text(), draft)

    def test_comment_retry_and_pull(self):
        sync.synchronize(False, set())
        path = sync.SCRATCH / "github/issues/9.md"
        sync.write(path, path.read_text() + "Answer")
        self.lose_response = True
        with self.assertRaises(RuntimeError):
            sync.synchronize(True, {path})
        self.assertEqual(sync.synchronize(True, {path}), 0)
        self.assertEqual(len(self.comments), 1)
        self.assertEqual(path.read_text().count("Answer"), 1)
        self.comments[0]["body"] = "Edited remotely"
        self.assertEqual(sync.synchronize(False, set()), 0)
        self.assertIn("Edited remotely", path.read_text())

    def test_changed_history_is_rejected(self):
        self.api("issues/9/comments", "POST", {"body": "Read only"})
        sync.synchronize(False, set())
        path = sync.SCRATCH / "github/issues/9.md"
        sync.write(path, path.read_text().replace("Read only", "Rewrite"))
        self.assertEqual(sync.synchronize(True, {path}), 1)
        self.assertEqual(self.comments[0]["body"], "Read only")


class LabelTests(unittest.TestCase):
    def test_create_missing_only(self):
        with patch.object(sync, "api", return_value=[{"name": "wontfix"}]) as api:
            sync.ensure_labels()
        self.assertEqual({args[0][2]["name"] for args in api.call_args_list[1:]},
                         {"needs-triage", "needs-info", "ready-for-agent", "ready-for-human"})
