# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Behavior Instructions

- **Report writing:** When asked to write a report, write all content directly into the report file. Do not print a summary of the report to the screen.

## Overview

This repository is a multi-project workspace running inside a Docker container. It contains scientific computing scripts, game development, mobile app development, web app planning, and PDF report generation. The container mounts the working directory at `/app` and launches `claude` as the entrypoint.

## Docker Setup

Build the image:
```
docker build -t claude-code .
```

Run interactively with a local directory mounted:
```
docker run -it --rm -v $(pwd):/app -e ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY claude-code
```

Persist Claude Code settings across runs:
```
docker run -it --rm -v $(pwd):/app -v $HOME/.claude:/root/.claude -e ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY claude-code
```

### Image Details
- Base: `node:20-slim`
- Global install: `@anthropic-ai/claude-code` (via npm)
- System packages: `git`, `curl`, `ca-certificates`
- Entrypoint: `claude`
- Working directory: `/app`

---

## Project Structure

### `AR/` — BTK Conductance Calculation (Physics / Python)

Scientific Python project computing BTK (Blonder-Tinkham-Klapwijk) conductance and Andreev reflection for six ordered superconducting states: `nor`, `cdw`, `sSC`, `dSC`, `APCDW`, `npdw`.

**Key files:**
- `btk_pdwy.py` / `btk_pdwy2.py` — main BTK calculation scripts
- `AR/cond_AR.md` — overview of six-state computation and output files
- `AR/ph_symmetry.md` — four particle-hole symmetry bugs found and fixed (2026-05-05)
- `AR/issue_20260504.md` — sSC coherence peak amplification and dSC gap parameter bug (fixed)
- `AR/issue_20260507.md` — APCDW unphysical dip root-cause analysis
- `AR/btk_cond_diff.md` — comparison between Python and Mathematica implementations

**Outputs:** HDF5, TXT, PDF/PNG figures (`btk_cond_AR_Z{Z}_NN{NN}_ebin{ebin}.*`)

**Known issues / bugs fixed:**
- Bug 1: Wrong evanescent hole decay sign (`q2V` Im should be `+|Im|`, not `-|Im|`)
- Bug 2: Hole block in `build_AM_BM` must use `np.conj(phase)`, not `phase`
- Bug 3: Energy grid not centred at E=0 — use `np.linspace` instead of offset array
- Bug 4: Hole interface hopping should use `tbM_func(at, ...)`, not `tbM_func((a-at)%a, ...)`
- dSC gap: `_Dqy[0]`/`_Dqx[0]` corrected from ±0.001 to ±0.025 (matching Mathematica reference)
- GVelocity: now uses eigenvector-overlap tracking with `fd_step=1e-4` (was energy-proximity)
- APCDW dip: caused by QR mixing of near-degenerate CDW modes; fix is to tighten threshold from 0.005 → 0.001 and increase fd_step to 1e-3

**Runtime:** ~20–60 minutes per full six-state run (NN=640, ebin=42, single core)

---

### `English/` — VocabMaster 1200 Android App (Flutter/Dart)

A fully-built Android vocabulary review app for 1,200 junior-high English words, compiled to APK.

**Key files:**
- `English/vocabmaster/` — Flutter project root
- `English/words.json` — 1,200-word dataset parsed from `sentence.md`
- `English/parse_words.js` — Node.js parser (sentence.md → words.json)
- `English/Eapp.md` — development planning report (10 steps, token estimates)
- `English/Eapp_process.md` — development progress report (all 10 steps completed 2026-05-04)
- `English/vocabmaster/build/app/outputs/flutter-apk/app-release.apk` — 23.2 MB release APK

**Tech stack:** Flutter 3.32.0, Dart, Riverpod, SharedPreferences, go_router, fl_chart

**Features:** Flashcard review (3D flip), Quiz (3 types: en→zh, zh→en, fill-blank), Progress stats (pie chart, streak), Bookmarks, Wrong-answer notebook, 3 color themes, font size adjustment, dark mode

**Install:** `adb install app-release.apk` or share APK file directly to Android phone (requires "Unknown sources" enabled)

---

### `fun/` — 坦克大戰 (Battle City) Game (Python/Pygame)

A complete NES-style Battle City clone, fully implemented and packaged.

**Key files:**
- `fun/tank_game/` — game source (12 modules)
- `fun/PLAN.md` — development plan (12 steps, token estimates)
- `fun/PROCESS.md` — completion report (all 12 steps done, 2026-05-03)
- `fun/tank_game/build.sh` / `build.bat` — PyInstaller packaging scripts

**Tech stack:** Python 3.10+, Pygame 2.5.2, PyInstaller 6.3.0

**Features:** 5 levels (escalating difficulty), 3 enemy types, 5 power-ups, procedural pixel art (no external assets), numpy wave-synthesis sound effects, full game state machine (Title→Playing→Stage Clear→Game Over)

**Run:**
```bash
cd fun/tank_game && pip install pygame && python main.py
```

**Package:**
```bash
./build.sh   # Linux/macOS → dist/BattleCity
build.bat    # Windows → dist/BattleCity.exe
```

---

### `idiom/` — 中文成語 APP Planning (Next.js/TypeScript)

A planned web app for learning 200 Chinese idioms extracted from a PDF.

**Key file:** `idiom/idiom_report.md` — full development plan (7 steps, total ~$7.84 estimated API cost)

**Planned tech stack:** Next.js 14 + TypeScript, Tailwind CSS, Zustand, Prisma, SQLite→PostgreSQL, Claude Files API (pdf parsing with claude-opus-4-7), Vercel + Supabase

**Status:** Planning complete. Implementation not yet started.

---

### `bugfix/` — Python Utility Scripts

**Key file:** `bugfix/md2pdf_cc.py` — Markdown-to-PDF conversion utility

---

### Root-level Node.js Report Generation Scripts

PDF report generators using `pdfmake` / `pdfkit` with Chinese font support:

| Script | Output |
|--------|--------|
| `generate_news_pdf_20260501.js` | Daily news PDF |
| `generate_btk_report.js` | BTK conductance report |
| `generate_code_review.js` | Code review report |
| `generate_tank_plan.js` / `generate_tank_plan_v2.js` | Tank game plan PDF |

Run any generator: `node <script>.js`

Dependencies: `pdfmake`, `pdfkit`, `@noto-pdf-ts/fonts-tc`, `sharp` (install via `npm install`)

---

## Environment Notes

- No Python installed by default in the Docker image; install as needed: `apt-get install python3 python3-pip`
- Flutter SDK was installed at `/opt/flutter` for the VocabMaster build (not persisted across container runs unless volume-mounted)
- Android SDK was installed at `/opt/android-sdk` (same caveat)
- `git` is installed inside the container for Claude Code diff/context reading
