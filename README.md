# Euroleague RAPM Dashboard

Regularized Adjusted Plus-Minus (RAPM) for Euroleague basketball, 2007-08 → 2025-26.
Play-type-conditional RAPM and lineup-pair synergy layers extend a ridge-regression
RAPM baseline, evaluated against a held-out 2025-26 season.

Built as part of an MSc thesis (UCAM, MSc in AI Applied to Sports). Dashboard renders
pre-computed Parquet artifacts only — no live model training happens in this app.

**Live app:** https://<your-subdomain>.streamlit.app _(update once deployed)_

## Tabs
- Tab 1: RAPM leaderboard (O/D split, 95% CI) — live
- Tab 2: Play-type radar _(coming Week 6)_
- Tab 3: Lineup-pair synergy _(coming Week 8)_
- Tab 4: Similarity finder _(coming Week 9)_
- Tab 5: Methodology _(coming Week 9)_

## Deployment
Hosted on **Streamlit Community Cloud** (share.streamlit.io), not Hugging Face Spaces as
originally scoped — HF removed free CPU-based Docker/Streamlit hosting in mid-2026, restricting
free accounts to Static Spaces or Gradio-on-ZeroGPU. Community Cloud is native to Streamlit,
free, and required no code changes. See Ch8 (Dashboard & Deployment) for the full note.

Weekly auto-refresh via GitHub Actions keeps the "current form" fit (`rapm_dash`, 2021-2025
rolling window) up to date. `rapm_baseline` (all-time) and `rapm_eval` (hold-out, 2020-2024)
are static reference fits, refreshed less frequently.

## Repo layout
```
├── requirements.txt
└── app/
    ├── streamlit_app.py
    └── warehouse/
        ├── rapm_dash.parquet
        └── rapm_baseline.parquet
```

## Local run
```bash
pip install -r requirements.txt
streamlit run app/streamlit_app.py
```

Source: https://github.com/Spyro1322/euroleague-rapm