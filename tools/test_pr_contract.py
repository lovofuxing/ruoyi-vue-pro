"""Run with python3 -B -m unittest discover -s tools. No network required."""
import io
import os
from pathlib import Path
import runpy
import subprocess
import sys
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch


GITHUB = Path(__file__).resolve().parents[1] / ".github"
CHECK = GITHUB / "scripts/pr-contract-check.py"
TEMPLATE = (GITHUB / "PULL_REQUEST_TEMPLATE.md").read_text(encoding="utf-8")
BODY = """Refs #42

## Summary
Show a notice
## Why
Track #42
## Approach
Reuse the existing view
## How I Tested
Ran `python3 -m unittest`
## Rollback Plan
Revert this change
## Out of Scope
Sending notifications
"""


class ContractTests(unittest.TestCase):
    def check(self, body, expected=0, *, response=None, **env):
        config = dict(PR_BODY=body, BASE_REF="main", ALLOWED_BASE="main",
                      GITHUB_REPOSITORY="example/backend")
        config.update(env)
        args = [str(CHECK)]
        if response is not None:
            args.append("--verify-issue")
        output = io.StringIO()
        with patch.dict(os.environ, config, clear=True), patch.object(sys, "argv", args), \
                patch("subprocess.run", return_value=response) as api, redirect_stdout(output):
            try:
                runpy.run_path(str(CHECK), run_name="__main__")
                status = 0
            except SystemExit as error:
                status = error.code
        self.assertEqual(status, expected, output.getvalue())
        if response is None:
            api.assert_not_called()
        return api

    def test_template_needs_a_real_number_and_six_filled_sections(self):
        filled = "\n".join(line + "\nVerified with `test`" if line.startswith("## ") else line
                           for line in TEMPLATE.splitlines())
        self.check(filled, 1)
        self.check(filled.replace("Refs #N", "Refs #42"))

    def test_issue_references(self):
        for ref in ("Refs #42", "Closes #42", "fixes #42", "Resolves example/frontend#42",
                    "Refs https://github.com/example/frontend/issues/42"):
            with self.subTest(ref=ref):
                self.check("<!-- help -->\r\n\r\n" + BODY.replace("Refs #42", ref))

    def test_invalid_or_hidden_first_line(self):
        for ref in ("", "<!-- Refs #42 -->", "Refs #0", "Refs #42x", "Summary\nRefs #42",
                    "Refs https://github.com/example/backend/pull/42", "Refs invalid#42"):
            with self.subTest(ref=ref):
                self.check(BODY.replace("Refs #42", ref), 1)

    def test_draft_and_ready_both_allowed(self):
        self.check(BODY, 0, PR_DRAFT="true")
        self.check(BODY, 0, PR_DRAFT="false")
        self.check(BODY, 0)
        self.check(BODY.replace("## Why", "## Other"), 1, PR_DRAFT="true")

    def test_existing_contract(self):
        self.check(BODY, 1, BASE_REF="other")
        self.check(BODY.replace("## Why", "## Other"), 1)
        self.check(BODY.replace("Show a notice", "<!-- empty -->"), 1)
        self.check(BODY.replace("## Summary", "## Temp").replace("## Why", "## Summary")
                   .replace("## Temp", "## Why"), 1)
        self.check(BODY.replace("`python3 -m unittest`", "all tests"), 1)

    def test_lookup_uses_the_referenced_repository(self):
        issue = subprocess.CompletedProcess([], 0, '{"number":42}')
        for ref, repo in (("Refs #42", "example/backend"), ("Closes example/ui#42", "example/ui"),
                          ("Refs https://github.com/example/ui/issues/42", "example/ui")):
            api = self.check(BODY.replace("Refs #42", ref), response=issue)
            api.assert_called_once()
            self.assertIn(f"repos/{repo}/issues/42", api.call_args.args[0])

    def test_lookup_rejects_pull_requests_and_failed_requests(self):
        self.check(BODY, 1, response=subprocess.CompletedProcess([], 0, '{"number":42,"pull_request":{}}'))
        self.check(BODY, 1, response=subprocess.CompletedProcess([], 1, ""))
        self.check(BODY, 1, response=subprocess.CompletedProcess([], 0, "invalid"))
