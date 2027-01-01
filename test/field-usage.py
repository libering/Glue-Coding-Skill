"""Run with Python's standard library and pwsh. Uses only temporary fixtures."""

import json
from pathlib import Path
import sqlite3
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1] / "docs/evals/field-usage"
SCRIPT = ROOT / "scripts/query-opencode-db.ps1"


class FieldUsage(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory(prefix="field usage # ")
        self.addCleanup(folder.cleanup)
        self.db = Path(folder.name) / "資料.db"
        self.report = self.db.parent / "output folder" / "report.md"
        con = sqlite3.connect(self.db)
        con.executescript("""
            CREATE TABLE session_v2 (
                id INTEGER PRIMARY KEY, directory TEXT, model TEXT, cost REAL,
                tokens_input INTEGER, tokens_output INTEGER,
                time_created INTEGER, time_updated INTEGER,
                summary_additions INTEGER, summary_deletions INTEGER
            );
            CREATE TABLE session_part (session_id INTEGER, type TEXT, data TEXT);
        """)
        con.close()

    def populate(self):
        con = sqlite3.connect(self.db)
        with con:
            for n in range(1, 5):
                directory = "glue-coding" if n == 3 else "other"
                con.execute("INSERT INTO session_v2 VALUES (?,?,?,?,?,?,?,?,?,?)",
                            (n, directory, '{"id":"private-model"}', n / 10,
                             n * 10, n * 2, 0, n * 1000, n * 4, n * 2))

            def call(n, name, args, status="completed"):
                data = {"name": name, "state": {"status": status, "input": args}}
                con.execute("INSERT INTO session_part VALUES (?, 'tool', ?)",
                            (n, json.dumps(data)))

            call(1, "skill", {"id": "glue-coding"})
            call(1, "skill", {"id": "glue-coding"})
            call(2, "read", {"path": r"project\glue-coding\SKILL.md"})
            call(3, "skill", {"id": "glue-coding"}, "error")
            call(3, "read", {"path": "other-glue-coding/SKILL.md"})
            call(4, "read", {"path": "glue-coding/SKILL.md.bak"})
            call(4, "skill", {"id": "other"})
            con.execute("INSERT INTO session_part VALUES (4, 'tool', 'malformed')")
        con.close()

    def run_report(self, *args, success=True):
        before = self.db.read_bytes() if self.db.exists() else None
        result = subprocess.run(
            ["pwsh", "-NoProfile", "-File", str(SCRIPT), "-DbPath", str(self.db),
             "-OutPath", str(self.report), *args], capture_output=True, timeout=30)
        self.assertTrue((result.returncode == 0) == success, "Unexpected script status")
        self.assertTrue(before == (self.db.read_bytes() if self.db.exists() else None))
        if success:
            self.assertFalse(result.stdout or result.stderr, "Expected a silent run")
            return self.report.read_text(encoding="utf-8")

    def test_cross_project_counts_and_means(self):
        self.populate()
        report = self.run_report("-IncludeAggregates")
        self.assertTrue("| 已載入 | 2 | 15 | 3 | 0.1500 | 1.5 | 6 | 3 |" in report)
        self.assertTrue("| 未觀察到載入 | 2 | 35 | 7 | 0.3500 | 3.5 | 14 | 7 |" in report)
        self.assertTrue("private-model" not in report and "other" not in report)
        self.assertTrue("非技能歸因" in report)

    def test_default_report_contains_only_schema(self):
        first = self.run_report()
        self.assertTrue("| 工作階段數 | INTEGER |" in first)
        self.populate()
        self.report = self.report.with_name("populated.md")
        self.assertTrue(first == self.run_report())

    def test_existing_report_is_preserved(self):
        first = self.run_report()
        self.run_report("-IncludeAggregates", success=False)
        self.assertTrue(first == self.report.read_text(encoding="utf-8"))

    def test_no_data_is_not_zero_cost(self):
        self.assertTrue("| 已載入 | 0 | — | — | — | — | — | — |" in
                        self.run_report("-IncludeAggregates"))

    def test_missing_db_is_not_created(self):
        self.db = self.db.with_name("missing.db")
        self.run_report(success=False)
        self.assertFalse(self.report.exists())

    def test_refuses_to_overwrite_input(self):
        self.report = self.db
        self.run_report(success=False)

    def test_prompts(self):
        rule = (ROOT / "prompts/heat-swap-rule.md").read_text(encoding="utf-8")
        self.assertTrue("CATEGORY_RULES_" not in rule and "這次不用" in rule)
        prompt = (ROOT / "prompts/session-end-recording.md").read_text(encoding="utf-8")
        lines = prompt.split("```json\n")[1].split("\n```")[0].splitlines()
        self.assertTrue(len(lines) == 1)
        record = json.loads(lines[0])
        self.assertEqual(set(record), {"session_id", "timestamp", "reason", "skill_loaded",
                                       "references_read", "user_rating", "notes"})
        self.assertIsInstance(record["skill_loaded"], bool)
        self.assertIsInstance(record["references_read"], list)
        local_example = ROOT / "raw/example.jsonl.example"
        if local_example.exists():
            self.assertTrue(local_example.read_text(encoding="utf-8").splitlines() == lines)


if __name__ == "__main__":
    unittest.main()
