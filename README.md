---
title: Euroleague RAPM
emoji: 🏀
colorFrom: indigo
colorTo: pink
sdk: docker
app_port: 8501
pinned: false
license: mit
---

# Euroleague RAPM Dashboard

Regularized Adjusted Plus-Minus (RAPM) for Euroleague basketball, 2007-08 → 2025-26.
Play-type-conditional RAPM and lineup-pair synergy layers extend a ridge-regression
RAPM baseline, evaluated against a held-out 2025-26 season.

Built as part of an MSc thesis (UCAM, MSc in AI Applied to Sports). Dashboard renders
pre-computed Parquet artifacts only — no live model training happens in this Space.

- Tab 1: RAPM leaderboard (O/D split, 95% CI)
- Tab 2: Play-type radar _(coming Week 6)_
- Tab 3: Lineup-pair synergy _(coming Week 8)_
- Tab 4: Similarity finder _(coming Week 9)_
- Tab 5: Methodology _(coming Week 9)_

Weekly auto-refresh via GitHub Actions keeps the "current form" fit (`rapm_dash`, 2021-2025
rolling window) up to date. `rapm_baseline` (all-time) and `rapm_eval` (hold-out, 2020-2024)
are static reference fits.

Served via a Docker Space (HF deprecated the native Streamlit SDK on 2025-04-30 in favor
of Docker + Streamlit, see huggingface.co/docs/hub/spaces-sdks-streamlit).

Source: https://github.com/Spyro1322/euroleague-rapm