#!/usr/bin/env bash
# smoke_test_dashboard.sh — clean-venv mirror test, updated for Tab 3.
#
# Run from the MIRROR repo root, not the main repo. The whole point is to test what
# Streamlit Community Cloud will actually see: only files that were pushed to the
# mirror, and only packages named in requirements.txt.
#
#   cd <mirror repo root> && bash smoke_test_dashboard.sh
#
# Exits non-zero on the first failure.

set -euo pipefail

VENV=".smoke_venv"
APP="app/streamlit_app.py"
PORT="${SMOKE_PORT:-8599}"

pass() { echo "  ok    $1"; }
fail() { echo "  FAIL  $1"; exit 1; }

echo "== 1. required files present in the mirror =="
# A module missing from the mirror fails the whole app on import, not just its tab.
for f in "$APP" app/tab2_shotcontext.py app/tab3_archetypes.py requirements.txt; do
  [[ -f "$f" ]] && pass "$f" || fail "$f missing from mirror"
done

echo "== 2. data artifacts present =="
# warehouse/ and data/ are gitignored in the main repo, so these reach the mirror
# only via refresh_dashboard.sh. A new artifact is the likeliest thing to be missed.
for f in app/warehouse/rapm_dash.parquet \
         app/warehouse/rapm_baseline.parquet \
         app/warehouse/shotctx_dash.parquet \
         app/warehouse/shotctx_baseline.parquet \
         app/warehouse/shotctx_archetypes_dash.parquet; do
  [[ -f "$f" ]] && pass "$f" || fail "$f missing — check refresh_dashboard.sh copies it"
done

echo "== 3. static checks =="
# streamlit_app.py defaults DATA_DIR to a warehouse/ beside itself. With the app in
# app/ and data in app/warehouse/, that resolves -- but only because both moved
# together. If either is relocated without RAPM_WAREHOUSE being set, every tab
# renders its "artifact not found" warning instead of failing loudly.
if [[ -d "app/warehouse" ]]; then
  pass "app/warehouse/ sits beside app/streamlit_app.py (DATA_DIR default resolves)"
else
  fail "app/warehouse/ not found beside the app — set RAPM_WAREHOUSE or move the data"
fi

if grep -rn "strech" --include=*.py . ; then
  fail "width='strech' typo present — Streamlit raises on an invalid width value"
fi
pass "no 'strech' typo"

if grep -rn -- "-0\.994" --include=*.py . ; then
  fail "withdrawn -0.994 figure still in source"
fi
pass "no withdrawn -0.994 figure"

grep -q "^plotly" requirements.txt && pass "plotly pinned" \
  || fail "plotly absent from requirements.txt (needed by tabs 2 and 3)"

grep -qE "^[a-zA-Z0-9_.-]+==" requirements.txt && pass "pins use ==" \
  || fail "requirements.txt has no == pins"

echo "== 4. clean venv from requirements.txt ONLY =="
rm -rf "$VENV"
python3 -m venv "$VENV"
# shellcheck disable=SC1091
source "$VENV/bin/activate"
python -m pip install --quiet --upgrade pip
# --only-binary=:all: surfaces the missing-wheel trap that caused the slow pandas
# source build, instead of silently compiling for several minutes.
if ! python -m pip install --quiet --only-binary=:all: -r requirements.txt; then
  echo "  note: wheel-only install failed; retrying to identify the culprit"
  python -m pip install -r requirements.txt || fail "requirements.txt does not install"
  fail "a pinned package has no wheel for $(python -V) — Community Cloud will build from source"
fi
pass "all pins install from wheels on $(python -V 2>&1)"

echo "== 5. modules import under the clean venv =="
python - <<'PY' || exit 1
import importlib, sys
sys.path.insert(0, "app")   # tab modules live in app/, imported bare by streamlit_app
for m in ("streamlit", "pandas", "plotly", "numpy", "pyarrow"):
    importlib.import_module(m)
for m in ("tab2_shotcontext", "tab3_archetypes"):
    importlib.import_module(m)
print("  ok    all app modules import")
PY

echo "== 6. artifacts load and carry the expected columns =="
python - <<'PY' || exit 1
import pandas as pd, sys
checks = {
    "app/warehouse/rapm_dash.parquet": {"name", "poss", "ORAPM", "DRAPM", "RAPM"},
    "app/warehouse/shotctx_dash.parquet": {"player_id", "bucket", "end", "value",
                                       "prior", "support", "reliable", "verdict"},
    "app/warehouse/shotctx_archetypes_dash.parquet": {"player_id", "label", "archetype",
                                                  "tot_support", "min_support", "prior"},
}
for path, cols in checks.items():
    df = pd.read_parquet(path)
    missing = cols - set(df.columns)
    if missing:
        print(f"  FAIL  {path} missing {sorted(missing)}"); sys.exit(1)
    if df.empty:
        print(f"  FAIL  {path} is empty"); sys.exit(1)
    print(f"  ok    {path} ({len(df)} rows)")

a = pd.read_parquet("app/warehouse/shotctx_archetypes_dash.parquet")
if not [c for c in a.columns if c.startswith("z__")]:
    print("  FAIL  archetypes file has no z__ columns"); sys.exit(1)
if a["label"].isna().any():
    print("  FAIL  archetypes file has null labels"); sys.exit(1)
print(f"  ok    {a['archetype'].nunique()} archetypes, no null labels")
PY

echo "== 7. app boots headless =="
streamlit run "$APP" --server.headless true --server.port "$PORT" \
  >/tmp/smoke_streamlit.log 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null || true' EXIT
for _ in $(seq 1 30); do
  sleep 1
  if curl -sf "http://localhost:$PORT/_stcore/health" >/dev/null 2>&1; then
    pass "server healthy on :$PORT"
    break
  fi
  if ! kill -0 $PID 2>/dev/null; then
    echo "--- streamlit log ---"; cat /tmp/smoke_streamlit.log
    fail "streamlit exited during startup"
  fi
done
curl -sf "http://localhost:$PORT/_stcore/health" >/dev/null 2>&1 \
  || { cat /tmp/smoke_streamlit.log; fail "server never became healthy"; }

if grep -qiE "traceback|error" /tmp/smoke_streamlit.log; then
  echo "--- streamlit log ---"; cat /tmp/smoke_streamlit.log
  fail "errors in the startup log"
fi
pass "clean startup log"

kill $PID 2>/dev/null || true
deactivate
rm -rf "$VENV"

echo
echo "SMOKE TEST PASSED"
echo "Headless boot does NOT exercise tab rendering — Streamlit runs a tab body only"
echo "when it is opened. After deploying, click through manually:"
echo "  - Tab 2 both windows, compare toggle on and off, all three End values"
echo "  - Tab 3 'By archetype' AND 'By player' (only the latter draws the highlight"
echo "    trace, and it builds its selectbox differently)"