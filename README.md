# Bupa ShiftGuard

ShiftGuard is a local web application with a React/Vite frontend, a Django REST backend, and an optional FastAPI AI service.
The backend connects to the team's hosted Supabase PostgreSQL database; you do not need to install PostgreSQL locally.

## Hosted prototype link:
[Azure hosted usable protoype link](https://powerpioneer-frontend-cga7d5auhwh7fjcb.southindia-01.azurewebsites.net/)

## Prerequisites

Install these before starting:

- **Git** to clone the repository.
- **Python 3.12 or newer** and `pip` for the backend (and optional AI service). Make sure Python is available on your `PATH`.
- **Node.js 20 or newer**, which includes `npm`, for the frontend.
- **Internet access** to download dependencies and connect to the team's Supabase project.
- **The Supabase connection details** for the team's project: session pooler host, database user and database password. Obtain them from the project owner; do not commit them or share them in source control.

The optional AI service also requires a **Google Gemini API key**. It uses the same Supabase database, so the same connection details are needed if you enable it.

The launchers use these local ports: frontend `5173`, backend `8000`, and optional AI service `8001`. **The launchers stop any process already listening on these ports**, so close anything else you run on them first.

Check your installations:

```text
git --version
python --version       # Windows
python3 --version      # macOS/Linux
node --version
npm --version
```

## Machine-specific configuration

Everything that differs per machine lives in git-ignored `.env` files. Nothing else needs to be configured for a standard local setup.

| File | Needed for | Required keys | Optional keys |
|---|---|---|---|
| `PowerPioneer-Backend-Core/.env` | Backend (always) | `SUPABASE_DB_PASSWORD`, `SUPABASE_DB_HOST`, `SUPABASE_DB_USER`, `SUPABASE_DB_NAME` | `SUPABASE_DB_PORT` (default `5432`), `AGENT_INTERNAL_KEY` |
| `PowerPioneer-AI/.env` | AI service (optional) | `GEMINI_API_KEY`, `SUPABASE_DB_HOST`, `SUPABASE_DB_USER`, `SUPABASE_DB_PASSWORD` | `SUPABASE_DB_NAME` (default `postgres`), `SUPABASE_DB_PORT`, `SMTP_*`, `AGENT_INTERNAL_KEY` |
| `PowerPioneer-Frontend/.env.local` | Not needed locally | – | `VITE_API_BASE_URL`, `VITE_AGENT_BASE_URL`, only to point the frontend somewhere other than the local servers |

### Backend `.env`

All four Supabase values are required. The backend has no built-in defaults, and the launchers stop with an `[ACTION NEEDED]` message if any of them is empty. Start from the template (`PowerPioneer-Backend-Core/.env.example`) and fill in:

```dotenv
SUPABASE_DB_PASSWORD=your-supabase-database-password
SUPABASE_DB_NAME=postgres
SUPABASE_DB_USER=postgres.<project-ref>
SUPABASE_DB_HOST=aws-1-ap-south-1.pooler.supabase.com
```

Use the **Session pooler** values from Supabase → **Connect** (port `5432`), with a user in the form `postgres.<project-ref>`. Do not use the direct `db.<project-ref>.supabase.co` host. It only works over IPv6 and fails on many networks and on Azure.

### Rules that apply to both `.env` files

- The backend and the AI service must use the **same** Supabase values.
- Leave `SUPABASE_DB_URL` unset. When it is set, the AI service uses it **instead of** the separate host, user and password values.
- `AGENT_INTERNAL_KEY` must be identical in both files, or unset in both, in which case both use the same local-demo default.
- Never commit `.env` files. Both are already covered by `.gitignore`.

## Setup on Windows

1. Clone the repository and open PowerShell in its root folder:

   ```powershell
   git clone https://github.com/supratik23/bupa-powerpioneer-2026.git
   cd bupa-powerpioneer-2026
   ```

2. Create the backend environment file and fill in the Supabase values (see [Backend `.env`](#backend-env)):

   ```powershell
   Copy-Item PowerPioneer-Backend-Core\.env.example PowerPioneer-Backend-Core\.env
   notepad PowerPioneer-Backend-Core\.env
   ```

   Set `SUPABASE_DB_PASSWORD`, `SUPABASE_DB_USER` and `SUPABASE_DB_HOST` to the values provided by the project owner (`SUPABASE_DB_NAME` is usually `postgres`), save, and close the file.

3. Start the project:

   ```powershell
   .\start-all.bat
   ```

   On the first run, the launcher creates a Python virtual environment, installs backend and frontend dependencies, applies database migrations, and attempts to seed demo data. It opens the frontend in your browser. Keep the server windows open while using the app; close them to stop the services.

## Setup on macOS and Linux

1. Clone the repository and open a terminal in its root folder:

   ```bash
   git clone https://github.com/supratik23/bupa-powerpioneer-2026.git
   cd bupa-powerpioneer-2026
   ```

2. Create the backend environment file and fill in the Supabase values (see [Backend `.env`](#backend-env)):

   ```bash
   cp PowerPioneer-Backend-Core/.env.example PowerPioneer-Backend-Core/.env
   ```

   Edit `PowerPioneer-Backend-Core/.env` in your preferred text editor. Set `SUPABASE_DB_PASSWORD`, `SUPABASE_DB_USER` and `SUPABASE_DB_HOST` to the values provided by the project owner (`SUPABASE_DB_NAME` is usually `postgres`), then save the file.

3. Start the project:

   ```bash
   ./start-all.sh
   ```

   If the script is not executable, run `chmod +x start-all.sh` once and then run it again. On the first run, the launcher creates a Python virtual environment, installs backend and frontend dependencies, applies database migrations, and attempts to seed demo data. Keep the terminal open while using the app; press **Ctrl+C** to stop the services.

## Optional AI service

The frontend and backend can run without the AI service. The launchers skip it unless `PowerPioneer-AI/.env` exists. To enable it, create that file (in `PowerPioneer-AI/`, **not** in `PowerPioneer-AI/langgraph-agent/`) with your Gemini API key and the same Supabase values as the backend:

```dotenv
GEMINI_API_KEY=your-gemini-api-key
SUPABASE_DB_HOST=aws-1-ap-south-1.pooler.supabase.com
SUPABASE_DB_PORT=5432
SUPABASE_DB_NAME=postgres
SUPABASE_DB_USER=postgres.<project-ref>
SUPABASE_DB_PASSWORD=your-supabase-database-password

# Optional: needed only for escalation emails (send_notification_email)
# SMTP_HOST=
# SMTP_PORT=587
# SMTP_USERNAME=
# SMTP_PASSWORD=
# SMTP_FROM_EMAIL=
```

Keep the real values private. The launcher installs the AI dependencies and starts the service on port `8001` when this configuration is present. The Gemini key is required for the AI service to start. The Supabase settings are required for check-ins, nudges, the Manager Copilot and every other database-backed tool. See `PowerPioneer-AI/config.py` for every available setting and its default.

### AI service folder layout

The AI service is laid out the same way locally and on Azure:

```text
PowerPioneer-AI/
├── .env                 # your local settings (git-ignored)
├── config.py            # settings loader; reads PowerPioneer-AI/.env
├── requirements.txt
├── startup_script.sh    # start command used on Azure
├── model_artifacts/     # XGBoost risk model
└── langgraph-agent/
    ├── .venv/           # created by the launcher
    └── app/             # FastAPI application
```

Because `config.py` sits one level above `app/`, the service must be started with `PowerPioneer-AI` on `PYTHONPATH`. The launchers do this for you. To start the AI service on its own (with the backend already running):

```powershell
# Windows (PowerShell)
cd PowerPioneer-AI\langgraph-agent
$env:PYTHONPATH = (Resolve-Path ..).Path
.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8001
```

```bash
# macOS/Linux
cd PowerPioneer-AI/langgraph-agent
PYTHONPATH="$(cd .. && pwd)" .venv/bin/python -m uvicorn app.main:app --host 127.0.0.1 --port 8001
```

Check it with <http://127.0.0.1:8001/health>, which should return `"status": "healthy"`.

## Updating an existing clone

If you set up the project before the AI service files moved up to `PowerPioneer-AI/`, do this once after `git pull`:

1. Move `PowerPioneer-AI/langgraph-agent/.env` to `PowerPioneer-AI/.env`.
2. Add `SUPABASE_DB_HOST`, `SUPABASE_DB_USER` and `SUPABASE_DB_NAME` to `PowerPioneer-Backend-Core/.env`. Use the same values as in the AI service's `.env`.

The existing virtual environments can stay where they are. There is no need to reinstall.

## Open the app

- Frontend: <http://localhost:5173>
- Backend API documentation: <http://127.0.0.1:8000/api/docs/>
- AI API documentation, when enabled: <http://127.0.0.1:8001/docs>

The frontend uses the local backend URLs by default, so no frontend environment file is needed for a standard local setup. Demo accounts are only available if demo seeding succeeds; see [PowerPioneer-Backend-Core/README.md](./PowerPioneer-Backend-Core/README.md) for the account details and backend-specific instructions.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Launcher says `[ACTION NEEDED] SUPABASE_DB_... is empty` | A required value is missing from `PowerPioneer-Backend-Core/.env`. See [Backend `.env`](#backend-env). |
| Launcher says `Skipping AI agent: PowerPioneer-AI/.env not found` | Create `PowerPioneer-AI/.env`, or move it up from `langgraph-agent/` (see [Updating an existing clone](#updating-an-existing-clone)). |
| Launcher says `Agent pip install failed - skipping agent` | Check your internet connection and Python version (3.12 or newer), then run the launcher again. |
| Login says "No active account found with the given credentials" | Emails are case-sensitive. Type the email exactly as registered, usually all lowercase. |
| The app shows "Cannot reach the server" | The backend window has stopped or shows an error. Check that window, often for a Supabase connection problem in `.env`. |
| AI features return `Unable to connect to the Supabase database` | Check the Supabase values in `PowerPioneer-AI/.env`: pooler host, `postgres.<project-ref>` user, no `SUPABASE_DB_URL`. The real error is printed in the AI service window as `Supabase Postgres connection error: ...`. |
| The Manager Copilot answers `403` | The Copilot is only available to managers and HR (staff) accounts. |
