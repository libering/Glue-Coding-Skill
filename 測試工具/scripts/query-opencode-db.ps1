[CmdletBinding()]
param(
    [string]$DbPath = (Join-Path $HOME '.local/share/opencode/opencode.db'),
    [string]$OutPath,
    [switch]$IncludeAggregates
)

$ErrorActionPreference = 'Stop'
$OutputEncoding = [Text.UTF8Encoding]::new($false)
$mode = if ($IncludeAggregates) { 'report' } else { 'schema' }
if (-not $OutPath) {
    $OutPath = Join-Path $PSScriptRoot "../reports/passive-$mode-$(Get-Date -Format yyyy-MM-dd).md"
}

# Keep file names out of the program text. Use the same snapshot for both groups.
$program = @'
from contextlib import closing
from pathlib import Path
import sqlite3
import sys

source, target = (Path(arg).resolve() for arg in sys.argv[1:3])
if not source.is_file() or target.suffix.lower() != ".md" or target.exists():
    sys.exit("Check the source and choose a new Markdown output file.")

query = r"""
WITH loaded AS (
    SELECT DISTINCT session_id
    FROM session_part
    WHERE type = 'tool' AND CASE WHEN json_valid(data) THEN
        json_extract(data, '$.state.status') = 'completed' AND (
            (json_extract(data, '$.name') = 'skill'
             AND json_extract(data, '$.state.input.id') = 'glue-coding')
            OR
            (json_extract(data, '$.name') = 'read'
             AND '/' || replace(lower(json_extract(data, '$.state.input.path')), '\', '/')
                 LIKE '%/glue-coding/skill.md')
        )
    END
), sessions AS (
    SELECT l.session_id IS NOT NULL AS active,
           CASE WHEN json_valid(s.model)
                THEN json_extract(s.model, '$.providerID', '$.id')
                ELSE s.model END AS model_group,
           s.tokens_input, s.tokens_output, s.cost,
           CASE WHEN s.time_updated >= s.time_created
                THEN (s.time_updated - s.time_created) / 1000.0 END AS seconds,
           s.summary_additions, s.summary_deletions
    FROM session_v2 s LEFT JOIN loaded l ON s.id = l.session_id
)
SELECT active, count(*), avg(tokens_input), avg(tokens_output), avg(cost),
       avg(seconds), avg(summary_additions), avg(summary_deletions),
       count(DISTINCT model_group)
FROM sessions GROUP BY active
"""

fields = (
    ("組別", "TEXT"), ("工作階段數", "INTEGER"),
    ("平均輸入用量", "REAL"), ("平均輸出用量", "REAL"),
    ("平均費用", "REAL"), ("平均時長（秒）", "REAL"),
    ("平均新增行數", "REAL"), ("平均刪除行數", "REAL"),
)

def render(rows):
    if sys.argv[3] == "schema":
        schema = fields + (("總工作階段數", "INTEGER"), ("各組模型種類數", "INTEGER"))
        return ["# 被動報表欄位", "", "| 欄位 | 型別 |", "|---|---|",
                *(f"| {name} | {kind} |" for name, kind in schema)]

    total = sum(row[0] for row in rows.values())
    lines = ["# glue-coding 使用統計", "", f"總工作階段數：{total}", "",
             "| " + " | ".join(name for name, _ in fields) + " |",
             "|---|" + "---:|" * (len(fields) - 1)]
    models = []
    for active, label in [(1, "已載入"), (0, "未觀察到載入")]:
        count, *means, model_count = rows.get(active, (0, *([None] * 6), 0))
        values = ["—" if v is None else f"{v:.4f}" if i == 2 else f"{v:.2f}".rstrip("0").rstrip(".")
                  for i, v in enumerate(means)]
        lines.append(f"| {label} | {count} | " + " | ".join(values) + " |")
        models.append(f"- {label}：{model_count}")
    lines.extend(["", "各組模型種類數：", *models, "",
                  "輸入、輸出用量與費用為工作階段累計，非技能歸因。",
                  "時長為建立至最後更新的秒數。缺值不計入平均，無資料以 — 表示。",
                  "未觀察到載入包括記錄不足的情況。報表僅供觀察趨勢。"])
    return lines

try:
    with closing(sqlite3.connect(source.as_uri() + "?mode=ro", uri=True)) as db:
        db.execute("PRAGMA query_only = ON")
        rows = {active: values for active, *values in db.execute(query)}
    report = "\n".join(render(rows)) + "\n"
    target.parent.mkdir(parents=True, exist_ok=True)
    with target.open("x", encoding="utf-8") as out:
        out.write(report)
except sqlite3.Error:
    sys.exit("Read-only query failed. Check database format and availability.")
except OSError:
    sys.exit("Cannot create the Markdown report.")
'@

$program | python -I -B -X utf8 - $DbPath $OutPath $mode
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
