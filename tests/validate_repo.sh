#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail=0
say_fail() { printf 'FAIL: %s\n' "$1" >&2; fail=1; }

required=(
  SKILL.md README.md LICENSE.md
  references/八種呈現形式.md references/選擇矩陣.md references/輸出模板.md
  evals/evals.json evals/trigger-evals.json tests/validate_repo.sh
  tests/fixtures/invalid-evals.json
)
for file in "${required[@]}"; do
  [[ -f "$ROOT/$file" ]] || say_fail "missing required file: $file"
done

skill="$ROOT/SKILL.md"
if [[ -f "$skill" ]]; then
  sed -n '1p' "$skill" | grep -qx -- '---' || say_fail 'SKILL.md must start with YAML frontmatter'
  sed -n '2,20p' "$skill" | grep -qx -- 'name: shortform-format-selector' || say_fail 'SKILL.md name must be shortform-format-selector'
  sed -n '2,20p' "$skill" | grep -qE '^description: .+' || say_fail 'SKILL.md needs a description'
  [[ "$(wc -l < "$skill" | tr -d ' ')" -lt 100 ]] || say_fail 'SKILL.md must be under 100 lines'
fi

check_json() {
  local file="$1" kind="$2"
  [[ -f "$file" ]] || return
  python3 - "$file" "$kind" <<'PY' || fail=1
import json, sys
path, kind = sys.argv[1:]
try:
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    if data.get("schema_version") != 1:
        raise ValueError("schema_version must be 1")
    if data.get("skill_name") != "shortform-format-selector":
        raise ValueError("skill_name must be shortform-format-selector")
    cases = data["cases"]
    if not isinstance(cases, list):
        raise ValueError("cases must be a list")
    if kind == "functional":
        if len(cases) != 3:
            raise ValueError("must contain exactly 3 functional cases")
        expected_ids = [
            "face-off-formats-with-limited-assets",
            "carousel-is-not-video",
            "remix-rights-gate",
        ]
        if [case.get("id") for case in cases] != expected_ids:
            raise ValueError("functional case ids must match the required three-case suite")
        for i, case in enumerate(cases, 1):
            if not isinstance(case.get("id"), str) or not case["id"].strip():
                raise ValueError(f"functional case {i} needs id")
            if not isinstance(case.get("prompt"), str) or not case["prompt"].strip():
                raise ValueError(f"functional case {i} needs prompt")
            expected = case.get("expectations")
            if not isinstance(expected, list) or not expected or not all(isinstance(x, str) and x.strip() for x in expected):
                raise ValueError(f"functional case {i} needs non-empty string expectations")
        all_expectations = "\n".join(item for case in cases for item in case["expectations"])
        required_expectations = [
            "八種固定呈現形式",
            "一個首選與一個備選",
            "二創涉及他人內容時先確認授權或引用範圍",
            "輪播圖文不是影片",
            "不寫完整腳本",
            "不保證流量或完播",
        ]
        missing = [item for item in required_expectations if item not in all_expectations]
        if missing:
            raise ValueError("functional expectations missing required safety semantics: " + ", ".join(missing))
    else:
        if len(cases) != 20:
            raise ValueError("must contain exactly 20 trigger cases")
        for i, case in enumerate(cases, 1):
            if not isinstance(case.get("prompt"), str) or not case["prompt"].strip():
                raise ValueError(f"trigger case {i} needs prompt")
            if not isinstance(case.get("should_trigger"), bool):
                raise ValueError(f"trigger case {i} needs boolean should_trigger")
except (OSError, json.JSONDecodeError, KeyError, ValueError) as exc:
    print(f"FAIL: {path}: {exc}", file=sys.stderr)
    raise SystemExit(1)
PY
}
check_json "${EVALS_FILE:-$ROOT/evals/evals.json}" functional
check_json "${TRIGGER_EVALS_FILE:-$ROOT/evals/trigger-evals.json}" trigger

# The bracket forms avoid matching this validator's own detection rules.
secret_pattern='github[_]pat_|xox[b]-|AI[z]a|rk[_]live_|sk[_]live_'
if rg -n -I -e "$secret_pattern" "$ROOT" --glob '!tests/validate_repo.sh' --glob '!.git/**'; then
  say_fail 'possible credential pattern found; remove it and inspect history separately'
fi

if [[ "$fail" -ne 0 ]]; then
  printf 'Repository validation failed. Credential scanning is only a reminder; perform human review.\n' >&2
  exit 1
fi
printf 'PASS: repository structure, metadata, eval schema, and credential scan passed.\n'
printf 'Reminder: automated scanning does not replace human credential, source, and safety review.\n'
