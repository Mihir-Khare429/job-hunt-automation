# Job Hunt Automation — Step-by-Step Setup Guide

Estimated setup time: ~30 minutes.

---

## Step 1: Start n8n

If you already have n8n running from the Resume Tailor project, skip this step.

```bash
cd ~/Desktop/Resume_Tailor_AI
./start.sh
```

Open [http://localhost:5678](http://localhost:5678) in your browser.

---

## Step 2: Create Your Google Docs

### 2a. Resume Doc
1. Go to [docs.google.com](https://docs.google.com) → **Blank document**
2. Paste your resume as **plain text** (no formatting needed)
3. Copy the Doc ID from the URL:
   ```
   https://docs.google.com/document/d/  ←YOUR_DOC_ID_HERE→  /edit
   ```
4. Save this ID — you'll need it in Step 5.

### 2b. Career Sites Doc
1. Create another **Blank document**
2. Paste your career site URLs, one per line (use `career_sites_template.txt` as a starter)
3. Copy its Doc ID the same way.

---

## Step 3: Create Your Google Sheets Tracker

1. Go to [sheets.google.com](https://sheets.google.com) → **Blank spreadsheet**
2. Rename the first sheet tab to: **Jobs**
3. In Row 1, add these exact headers (one per cell, A through N):

| A | B | C | D | E | F | G | H | I | J | K | L | M | N |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Job ID | Job Title | Company | Location | Remote | Salary Range | Application URL | Date Found | Days Since Posted | Sponsors Visa | Match Score | Match Summary | Source | Status |

4. Copy the Spreadsheet ID from the URL:
   ```
   https://docs.google.com/spreadsheets/d/  ←YOUR_SPREADSHEET_ID→  /edit
   ```

**Optional — add conditional formatting for Match Score (column K):**
- Select column K → Format → Conditional formatting
- Green fill: `>=8`
- Yellow fill: `>=5` and `<8`
- Red fill: `<5`

---

## Step 4: Get Your API Keys

### Apify
1. Sign up at [apify.com](https://apify.com) (free tier includes $5/mo credit)
2. Settings → Integrations → **API Token** → copy it
3. Go to the Apify Store, search **"LinkedIn Jobs Scraper"**
4. Copy the Actor ID (format: `~linkedin-jobs-scraper` or a UUID)

### Anthropic
1. Go to [console.anthropic.com](https://console.anthropic.com) → API Keys → **Create key**
2. Copy the key (starts with `sk-ant-...`)

---

## Step 5: Build Your LinkedIn Search URL

1. Go to [linkedin.com/jobs/search](https://www.linkedin.com/jobs/search)
2. Search for your target role + location
3. Apply filters (Experience Level, Job Type, etc.)
4. Copy the full URL from your browser
5. Append `&f_TPR=r86400` to limit results to the last 24 hours

Example:
```
https://www.linkedin.com/jobs/search/?keywords=software+engineer&location=San+Francisco&f_TPR=r86400
```

---

## Step 6: Import the Workflow into n8n

1. In n8n → **Workflows** → **Add Workflow** → **Import from File**
2. Select `job_hunt_workflow.json`
3. Open the imported workflow

---

## Step 7: Configure the ⚙️ Config Node

Click the **⚙️ Config – Edit Me** node and fill in all fields:

```
RESUME_DOC_ID        → from Step 2a
CAREER_SITES_DOC_ID  → from Step 2b
SPREADSHEET_ID       → from Step 3
SHEET_NAME           → Jobs
APIFY_TOKEN          → from Step 4
APIFY_ACTOR_ID       → from Step 4
ANTHROPIC_API_KEY    → from Step 4
LINKEDIN_SEARCH_URL  → from Step 5
MAX_LINKEDIN_RESULTS → 50 (reduce to 25 if Apify times out)
AI_MODEL             → claude-haiku-4-5-20251001
```

---

## Step 8: Connect Google Credentials

1. In n8n → **Settings** → **Credentials** → **Add Credential**
2. Search for **Google Docs OAuth2** → follow the OAuth flow
3. Repeat for **Google Sheets OAuth2**
4. Back in the workflow, click each Google node and assign the matching credential

The four Google nodes are:
- **Get Resume Doc** → Google Docs OAuth2
- **Get Career Sites Doc** → Google Docs OAuth2
- **Load Existing Job IDs** → Google Sheets OAuth2
- **Save Jobs to Sheet** → Google Sheets OAuth2

---

## Step 9: Test the Workflow

1. Click **Execute Workflow** (the play button, top right)
2. Watch each node execute — green checkmarks mean success
3. Check your Google Sheet — new rows should appear within 3–4 minutes
4. If a node fails, click it to see the error details

**Expected first-run behavior:**
- "Load Existing Job IDs" may return empty — that's fine, it just means all jobs are new
- The workflow will still write all discovered jobs to the sheet

---

## Step 10: Activate for Daily Runs

Once the test run succeeds:
1. Click **Save** (top right)
2. Toggle the workflow to **Active** (top right switch)
3. The cron trigger will now run at **8:00 AM every day** automatically

---

## Troubleshooting Quick Reference

| Symptom | Likely Cause | Fix |
|---------|-------------|-----|
| Google Sheets read fails on first run | Sheet is empty | Expected — workflow handles it |
| Apify run times out | Scraper too slow | Increase Wait node to 3–4 min, or set `MAX_LINKEDIN_RESULTS=25` |
| Claude returns parse errors | Malformed JSON response | Check Match Summary column for raw error; re-run usually fixes it |
| Career site returns 0 jobs | Wrong URL format | Greenhouse: `greenhouse.io/COMPANY` (not a specific job URL) |
| `401 Unauthorized` on Anthropic | Expired or wrong API key | Regenerate at console.anthropic.com and update Config node |
| Google OAuth fails | Token expired | Re-authorize the credential in n8n Settings → Credentials |

---

## Cost Estimate

| Service | Daily Cost |
|---------|-----------|
| Apify (LinkedIn scraper) | ~$0.05–0.15/day |
| Anthropic Claude (50 jobs × ~500 tokens) | ~$0.01–0.05/day |
| n8n Cloud | Free tier or ~$20/mo |
| Google APIs | Free (within quota) |
| **Total** | **~$0.06–0.20/day** |
