# Daily Job Hunt Automation

> **Status:** Production-ready. Import the workflow, set your env vars, deploy free to Railway.

An n8n workflow that automatically aggregates job listings from LinkedIn and company career pages every day, scores each one against your resume using Claude AI, and saves everything to a Google Sheet — with zero manual effort.

---

## Features

- **LinkedIn scraping** via Apify — pulls fresh postings daily based on your search URL
- **Career page crawling** — natively parses Greenhouse, Lever, and Workday job boards via their JSON APIs
- **AI-powered resume matching** — Claude rates each job 1–10 against your resume, explains the fit, and flags visa sponsorship (Yes / No / Unknown)
- **Deduplication** — hash-based job IDs ensure the same listing is never added twice
- **Google Sheets tracker** — append-only log with 14 columns including salary, days since posted, source, and application status
- **Daily cron schedule** — runs at 8 AM automatically; fully unattended

---

## Project Files

| File | Purpose |
|------|---------|
| `job_hunt_workflow.json` | Import this into n8n — the complete, ready-to-run workflow |
| `JOB_HUNT_SETUP_GUIDE.md` | Step-by-step setup + Railway deployment instructions |
| `career_sites_template.txt` | Starter list of Greenhouse / Lever / Workday URLs |
| `Dockerfile` | Container image for Railway / Render deployment |
| `railway.json` | One-click Railway deployment config |
| `.env.example` | Copy to `.env` for local dev — never commit the real `.env` |
| `README.md` | This file |

---

## How It Works

```
[8 AM Cron]
    │
    ▼
[⚙️ Config]  ← All keys & IDs in one place
    │
    ▼
[Google Docs]  ← Resume text + career site URLs
    │
    ▼
[Google Sheets]  ← Load existing job IDs for deduplication
    │
    ▼
[Apify]  ← Start LinkedIn Jobs Scraper run
    │
    ▼
[Wait 2 min]  ← Scraper finishes in the background
    │
    ▼
[Fetch Results]  ← LinkedIn jobs from Apify dataset
    │
    ▼
[Crawl Career Sites]  ← Greenhouse / Lever / Workday APIs
    │
    ▼
[Claude AI]  ← Score each new job vs resume, detect visa sponsorship
    │
    ▼
[Google Sheets]  ← Append only new, AI-enriched rows
```

---

## Prerequisites

| Service | Free Tier | What It's Used For |
|---------|-----------|-------------------|
| [n8n](https://n8n.io) | Self-hosted free / Cloud trial | Workflow engine |
| [Google Account](https://google.com) | Free | Docs (resume + sites) + Sheets (tracker) |
| [Apify](https://apify.com) | $5/mo free credit | LinkedIn job scraper |
| [Anthropic](https://console.anthropic.com) | Pay-as-you-go | Claude AI scoring (~$0.01–0.05/day) |

---

## Quick Start

### 1. Import the Workflow
In n8n → Workflows → Add Workflow → **Import from File** → select `job_hunt_workflow.json`

### 2. Prepare Your Google Docs

**Resume Doc** — create a Google Doc and paste your resume as plain text.

**Career Sites Doc** — create a Google Doc with one career page URL per line:
```
https://boards.greenhouse.io/stripe
https://jobs.lever.co/airbnb
https://stripe.myworkdayjobs.com/en-US/stripe_jobs
```
See `career_sites_template.txt` for a larger starter list.

### 3. Set Up Google Sheets
Create a spreadsheet with a sheet named **Jobs** and add these headers in Row 1:

```
Job ID | Job Title | Company | Location | Remote | Salary Range | Application URL | Date Found | Days Since Posted | Sponsors Visa | Match Score | Match Summary | Source | Status
```

### 4. Configure the ⚙️ Config Node
Open the workflow and fill in the **⚙️ Config – Edit Me** node:

| Field | Where to Get It |
|-------|----------------|
| `RESUME_DOC_ID` | Google Doc URL: `.../document/d/`**`THIS`**`/edit` |
| `CAREER_SITES_DOC_ID` | Same pattern for your career sites Doc |
| `SPREADSHEET_ID` | Google Sheets URL: `.../spreadsheets/d/`**`THIS`**`/edit` |
| `SHEET_NAME` | Tab name in your spreadsheet (default: `Jobs`) |
| `APIFY_TOKEN` | apify.com → Settings → Integrations → API Token |
| `APIFY_ACTOR_ID` | apify.com/store → search "LinkedIn Jobs Scraper" → copy ID |
| `ANTHROPIC_API_KEY` | console.anthropic.com → API Keys |
| `LINKEDIN_SEARCH_URL` | Build at linkedin.com/jobs/search — add `&f_TPR=r86400` for last 24h |

### 5. Connect Google Credentials
In n8n Settings → Credentials, create **Google Docs OAuth2** and **Google Sheets OAuth2**, then assign them to the four Google nodes in the workflow.

### 6. Test & Activate
Click **Execute Workflow** to do a manual test run. Once jobs appear in your sheet, toggle the workflow **Active**.

---

## Google Sheets Column Reference

| Column | Description |
|--------|-------------|
| Job ID | Unique hash — do not edit (used for deduplication) |
| Job Title | Role name |
| Company | Company name |
| Location | City / region |
| Remote | Yes / No |
| Salary Range | Extracted from listing when available |
| Application URL | Direct link to apply |
| Date Found | Date this workflow discovered the job |
| Days Since Posted | Age of the posting |
| Sponsors Visa | Yes / No / Unknown (Claude-detected from description) |
| Match Score | 1–10 fit score vs your resume (Claude-scored) |
| Match Summary | 2–3 sentence explanation of fit and gaps |
| Source | LinkedIn / Greenhouse / Lever / Workday |
| Status | **You update this**: New → Applied → Interview → Offer → Rejected |

**Tip:** Add conditional formatting — color Match Score green (8–10), yellow (5–7), red (1–4) — to instantly spot the best matches.

---

## Supported Career Site Formats

| URL Pattern | Method | Notes |
|-------------|--------|-------|
| `greenhouse.io/COMPANY` | Greenhouse JSON API | Full job details, descriptions |
| `lever.co/COMPANY` | Lever JSON API | Full job details, tags |
| `TENANT.myworkdayjobs.com` | Workday internal API | Title + location only |
| Anything else | Flagged for manual review | Added to sheet with a note |

---

## Customization

**Change the run time** — edit the cron expression in the trigger node:
```
0 8 * * *      →  8:00 AM daily
0 7 * * 1-5   →  7:00 AM weekdays only
0 8,18 * * *  →  8 AM and 6 PM daily
```

**Use a more powerful Claude model** — change `AI_MODEL` in Config:
- `claude-haiku-4-5-20251001` — fast, cheap (default)
- `claude-sonnet-4-6` — more nuanced analysis, better for complex roles

**Add more LinkedIn searches** — duplicate the Apify start/wait/fetch block for a second search URL targeting different keywords or locations.

**Get notified of high matches** — add a Slack or Email node after the Save node, filtered to `matchScore >= 8`.

---

## Troubleshooting

**Google Sheets read fails on first run** — expected; the sheet is empty. The workflow handles it gracefully and will write normally.

**Apify run times out** — increase the Wait node from 2 to 3–4 minutes, or lower `MAX_LINKEDIN_RESULTS` to 25.

**Claude returns parse errors** — the AI response wasn't valid JSON. The workflow catches this and writes the raw error to Match Summary so you can investigate.

**Career site returns 0 jobs** — double-check the URL format. Greenhouse needs `greenhouse.io/COMPANY` (not the full job listing URL). Lever needs `lever.co/COMPANY`.

---

## Architecture Notes

- All nodes are sequential for simplicity and debuggability
- Code nodes use `runOnceForAllItems` mode — they receive all data at once rather than looping per item
- Previous node data is accessed via `$('Node Name').first().json` across the chain
- The deduplication ID is deterministic (built from source + job ID or URL hash) so the same job always generates the same ID across runs
- Claude is called with a 300ms throttle between requests to stay within rate limits

---

## Free Deployment on Railway

Railway gives you $5/mo free credit — more than enough to run n8n 24/7.

### 1. Push to GitHub
```bash
git init
git add .
git commit -m "Initial commit"
gh repo create job-hunt-automation --public --source=. --push
```

### 2. Deploy to Railway
1. Go to [railway.app](https://railway.app) → **New Project** → **Deploy from GitHub repo**
2. Select your repo — Railway auto-detects the `Dockerfile`
3. Add a **Volume** at `/home/node/.n8n` so n8n data persists across restarts
4. Go to **Variables** and add every key from `.env.example`:

```
N8N_ENCRYPTION_KEY     → generate with: openssl rand -hex 32
N8N_HOST               → your-app.up.railway.app
N8N_PROTOCOL           → https
WEBHOOK_URL            → https://your-app.up.railway.app/
GENERIC_TIMEZONE       → America/New_York
RESUME_DOC_ID          → your value
CAREER_SITES_DOC_ID    → your value
SPREADSHEET_ID         → your value
APIFY_TOKEN            → your value
APIFY_ACTOR_ID         → your value
ANTHROPIC_API_KEY      → your value
LINKEDIN_SEARCH_URL    → your value
```

5. Click **Deploy** — Railway builds and starts n8n
6. Open `https://your-app.up.railway.app` → import `job_hunt_workflow.json` → add Google credentials → activate

### Environment Variable Security
- All secrets are set as Railway environment variables — never in code
- The workflow reads them via `$env.<NAME>` at runtime
- Rotating a key = update one Railway variable, no code change needed

---

## Resume Bullets (for your own resume)

> **Automated Job Hunt Pipeline** | n8n, Anthropic Claude API, Apify, Google Sheets API
> - Engineered a fully automated daily job aggregation workflow using n8n that scrapes LinkedIn via Apify and crawls Greenhouse, Lever, and Workday career pages, consolidating 50+ listings per run from multiple sources
> - Integrated Anthropic Claude via REST API to perform AI-driven resume-to-job-description matching, generating a 1–10 fit score, skill gap summary, and visa sponsorship classification for every new listing
> - Built a deduplication engine using hash-based job IDs and a Google Sheets lookup to ensure zero repeat entries across daily runs, maintaining a clean, append-only tracker
> - Designed a modular config-driven architecture with a single node controlling all API keys, document IDs, and search parameters, enabling zero-code reconfiguration
> - Automated end-to-end data pipeline: Google Docs → Apify scraper → Claude AI enrichment → Google Sheets, running on a cron schedule with no manual intervention
