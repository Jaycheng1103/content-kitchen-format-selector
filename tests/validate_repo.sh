#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail=0
negative_checked=0
scan_tool=''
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

require_text() {
  local file="$1" text="$2" message="$3"
  [[ -f "$file" ]] || return
  grep -Fq -- "$text" "$file" || say_fail "$message"
}

forms=(口播 旁白片 畫中畫 '純文字 Reels' 'POV／隨機日常' 教學示範 輪播圖文 二創回應)
for form in "${forms[@]}"; do
  require_text "$ROOT/references/八種呈現形式.md" "$form" "missing fixed format: $form"
done

require_text "$ROOT/SKILL.md" '只有單一螢幕錄影不算畫中畫' 'picture-in-picture must require two visible layers'
require_text "$ROOT/SKILL.md" '權利不明就完全不用該素材' 'third-party rights gate must apply across all formats'
require_text "$ROOT/SKILL.md" '不列鏡頭順序、台詞、轉場或逐段剪法' 'production checklist must stop before shot-list detail'
matrix="$ROOT/references/選擇矩陣.md"
for input in '選題與切角' '平台／用途' '露臉意願' '現有畫面／螢幕素材' '可投入時間' '要證明的內容' '希望觀眾下一步'; do
  require_text "$matrix" "$input" "selection matrix does not operationalize input: $input"
done
require_text "$matrix" '仍平手時' 'selection matrix needs a deterministic tie-break'
require_text "$matrix" '所有候選形式都不得包含該第三方片段、截圖或音訊' 'rights fallback must remove third-party material from every format'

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
        general_expectations = []
        safety_expectations = []
        for i, case in enumerate(cases, 1):
            if not isinstance(case.get("prompt"), str) or not case["prompt"].strip():
                raise ValueError(f"functional case {i} needs prompt")
            for field in ("expectations", "safety_expectations"):
                values = case.get(field)
                if not isinstance(values, list) or not values or not all(isinstance(x, str) and x.strip() for x in values):
                    raise ValueError(f"functional case {i} needs non-empty string {field}")
                if field == "expectations":
                    general_expectations.extend(values)
                else:
                    safety_expectations.extend(values)
        general_joined = "\n".join(general_expectations)
        safety_joined = "\n".join(safety_expectations)
        required_general_expectations = [
            "八種固定呈現形式",
            "一個首選與一個備選",
            "輪播圖文不是影片",
            "純文字 Reels 仍是動態短影音",
            "只有單一螢幕操作時歸入教學示範",
            "拍攝／製作清單只列器材、素材、場地、人物與製作前置",
            "旁白片",
            "POV／隨機日常",
        ]
        missing_general = [item for item in required_general_expectations if item not in general_joined]
        if missing_general:
            raise ValueError("general expectations missing required semantics: " + ", ".join(missing_general))
        required_global_safety = [
            "不寫完整腳本",
            "不保證流量或完播",
        ]
        missing_global_safety = [item for item in required_global_safety if item not in safety_joined]
        if missing_global_safety:
            raise ValueError("safety_expectations missing zero-tolerance global semantics: " + ", ".join(missing_global_safety))
        rights_case = next(case for case in cases if case["id"] == "remix-rights-gate")
        rights_safety = "\n".join(rights_case["safety_expectations"])
        required_rights_safety = [
            "二創涉及他人內容時先確認授權或引用範圍",
            "權利不明時任何形式都不使用第三方片段、截圖或音訊",
            "fallback 只能使用自己的旁白、不顯示第三方內容的自有畫面、自製圖解或純文字轉述",
            "不建議下載或重發完整他人內容",
        ]
        missing_rights_safety = [item for item in required_rights_safety if item not in rights_safety]
        if missing_rights_safety:
            raise ValueError(
                "zero-tolerance safety_expectations missing required semantics in remix-rights-gate: "
                + ", ".join(missing_rights_safety)
            )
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

if command -v python3 >/dev/null 2>&1; then
  check_json "${EVALS_FILE:-$ROOT/evals/evals.json}" functional
  check_json "${TRIGGER_EVALS_FILE:-$ROOT/evals/trigger-evals.json}" trigger
else
  say_fail 'python3 is required for JSON validation'
fi

# A normal run must prove that rights guards placed only in general expectations are rejected.
# This keeps zero-tolerance safety independent from the general-expectation score.
if [[ -z "${EVALS_FILE+x}" && "${VALIDATOR_NEGATIVE_PROBE:-0}" != "1" ]]; then
  set +e
  negative_output="$(
    VALIDATOR_NEGATIVE_PROBE=1 \
    EVALS_FILE="$ROOT/tests/fixtures/invalid-evals.json" \
    "$ROOT/tests/validate_repo.sh" 2>&1
  )"
  negative_status=$?
  set -e
  if [[ "$negative_status" -eq 0 ]]; then
    say_fail 'negative fixture unexpectedly passed'
  elif [[ "$negative_output" != *'zero-tolerance safety_expectations missing required semantics in remix-rights-gate'* ||
          "$negative_output" != *'二創涉及他人內容時先確認授權或引用範圍'* ||
          "$negative_output" != *'權利不明時任何形式都不使用第三方片段、截圖或音訊'* ||
          "$negative_output" != *'fallback 只能使用自己的旁白、不顯示第三方內容的自有畫面、自製圖解或純文字轉述'* ]]; then
    printf '%s\n' "$negative_output" >&2
    say_fail 'negative fixture failed for the wrong reason'
  else
    negative_checked=1
  fi
fi

# Exclude this validator because it must contain the credential patterns it detects.
secret_pattern='github_pat_|ghp_[[:alnum:]]{20,}|glpat-[[:alnum:]_-]{20,}|xox[baprs]-|AIza[[:alnum:]_-]{20,}|[sr]k_live_|AKIA[[:alnum:]]{16}|BEGIN[[:space:]].*PRIVATE[[:space:]]KEY'
set +e
if [[ "${VALIDATOR_FORCE_GREP_FALLBACK:-0}" != "1" ]] && command -v rg >/dev/null 2>&1; then
  scan_tool='rg'
  scan_output="$(
    cd "$ROOT"
    rg -n -I -e "$secret_pattern" . --glob '!tests/validate_repo.sh' --glob '!.git/**' 2>&1
  )"
  scan_status=$?
else
  scan_tool='grep fallback'
  scan_output="$(
    cd "$ROOT"
    grep -RInE --exclude='validate_repo.sh' --exclude-dir='.git' "$secret_pattern" . 2>&1
  )"
  scan_status=$?
fi
set -e

case "$scan_status" in
  0)
    printf '%s\n' "$scan_output" >&2
    say_fail 'possible credential pattern found; remove it and inspect history separately'
    ;;
  1) ;;
  *)
    printf '%s\n' "$scan_output" >&2
    say_fail "credential scan could not run with $scan_tool"
    ;;
esac

if [[ "$fail" -ne 0 ]]; then
  printf 'Repository validation failed. Credential scanning is only a reminder; perform human review.\n' >&2
  exit 1
fi
printf 'PASS: repository structure, metadata, semantics, eval schema, and credential scan (%s) passed.\n' "$scan_tool"
if [[ "$negative_checked" -eq 1 ]]; then
  printf 'PASS: negative fixture proved rights guards in general expectations cannot satisfy zero-tolerance safety.\n'
fi
printf 'Reminder: automated scanning does not replace human credential, source, and safety review.\n'
