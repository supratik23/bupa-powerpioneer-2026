@echo off
REM ============================================================
REM  ShiftGuard - one-click start for backend + frontend (+ AI agent)
REM  Double-click this file, or run:  start-all.bat
REM  Opens windows for:
REM    Backend   (Django, Supabase Postgres)  port 8000
REM    Frontend  (Vite)                       port 5173
REM    AI agent  (FastAPI/LangGraph)          port 8001  - only if its .env exists
REM ============================================================
setlocal
set "ROOT=%~dp0"
set "BACKEND=%ROOT%PowerPioneer-Backend-Core"
set "FRONTEND=%ROOT%PowerPioneer-Frontend"
REM AI_ROOT holds config.py, requirements.txt and .env; AGENT holds app\ and the agent's .venv
set "AI_ROOT=%ROOT%PowerPioneer-AI"
set "AGENT=%ROOT%PowerPioneer-AI\langgraph-agent"
set "AGENT_PORT=8001"
set "BACKEND_PORT=8000"
set "FRONTEND_PORT=5173"

REM ---- Check tools ----
where python >nul 2>nul || (echo [ERROR] Python not found. Install it from python.org & pause & exit /b 1)
where npm    >nul 2>nul || (echo [ERROR] Node.js/npm not found. Install it from nodejs.org & pause & exit /b 1)

REM ---- Backend setup ----
echo.
echo === Backend setup ===
cd /d "%BACKEND%" || (echo [ERROR] Backend folder not found & pause & exit /b 1)

REM The backend uses the team Supabase database; settings.py has no defaults, so all four values are required in .env
if not exist ".env" (
    copy /y ".env.example" ".env" >nul
    echo [ACTION NEEDED] Created PowerPioneer-Backend-Core\.env from .env.example.
    echo                 Open it, set the SUPABASE_DB_* values, then run start-all.bat again.
    pause & exit /b 1
)
for %%K in (SUPABASE_DB_PASSWORD SUPABASE_DB_HOST SUPABASE_DB_USER SUPABASE_DB_NAME) do (
    findstr /r /c:"^%%K=..*" ".env" >nul || (
        echo [ACTION NEEDED] %%K is empty in PowerPioneer-Backend-Core\.env
        echo                 Set it ^(see .env.example^), then run start-all.bat again.
        pause & exit /b 1
    )
)

if not exist ".venv\Scripts\python.exe" (
    echo Creating virtual environment...
    python -m venv .venv || (echo [ERROR] Could not create venv & pause & exit /b 1)
)

echo Installing Python packages...
".venv\Scripts\python.exe" -m pip install -q --upgrade pip
".venv\Scripts\python.exe" -m pip install -q -r requirements.txt || (echo [ERROR] pip install failed & pause & exit /b 1)

echo Applying database migrations (Supabase)...
".venv\Scripts\python.exe" manage.py migrate || (echo [ERROR] migrate failed - check SUPABASE_DB_PASSWORD and your network & pause & exit /b 1)

echo Seeding demo data (skipped if the database already has employees)...
".venv\Scripts\python.exe" manage.py seed_data >nul 2>nul && echo Demo data created. || echo Demo data already present.

REM ---- Frontend setup ----
echo.
echo === Frontend setup ===
cd /d "%FRONTEND%" || (echo [ERROR] Frontend folder not found & pause & exit /b 1)

if not exist "node_modules" (
    echo Installing npm packages - first run, this can take a minute...
    call npm install || (echo [ERROR] npm install failed & pause & exit /b 1)
)

REM ---- AI agent setup (optional) ----
set "START_AGENT=0"
echo.
echo === AI agent setup ===
if not exist "%AI_ROOT%\.env" (
    echo Skipping AI agent: PowerPioneer-AI\.env not found ^(needs GEMINI_API_KEY^).
    goto :launch
)
cd /d "%AGENT%" || goto :launch
if not exist ".venv\Scripts\python.exe" (
    echo Creating AI agent virtual environment...
    python -m venv .venv || (echo [WARN] Could not create agent venv - skipping agent & goto :launch)
)
echo Installing AI agent packages - first run, this can take a few minutes...
".venv\Scripts\python.exe" -m pip install -q --upgrade pip
".venv\Scripts\python.exe" -m pip install -q -r "%AI_ROOT%\requirements.txt" || (echo [WARN] Agent pip install failed - skipping agent & goto :launch)
set "START_AGENT=1"

REM ---- Launch ----
:launch
REM ---- Free the ports: stop anything still listening from a previous run ----
echo.
echo === Freeing ports %BACKEND_PORT%, %AGENT_PORT%, %FRONTEND_PORT% ===
call :kill_port %BACKEND_PORT%
call :kill_port %AGENT_PORT%
call :kill_port %FRONTEND_PORT%
REM Give Windows a moment to release the sockets
timeout /t 2 /nobreak >nul

echo.
echo === Starting servers ===
start "ShiftGuard Backend"  cmd /k "cd /d "%BACKEND%" && .venv\Scripts\python.exe manage.py runserver 127.0.0.1:%BACKEND_PORT%"
start "ShiftGuard Frontend" cmd /k "cd /d "%FRONTEND%" && npm run dev -- --port %FRONTEND_PORT% --strictPort"
REM Agent must run from its own folder (MCP servers are resolved relative to it) and on 8001 to avoid Django's 8000.
REM config.py lives one level up in PowerPioneer-AI, so put that on PYTHONPATH (same as PowerPioneer-AI\startup_script.sh on Azure).
REM Set here, after the backend window started, so Django never sees it.
set "PYTHONPATH=%AI_ROOT%"
if "%START_AGENT%"=="1" start "ShiftGuard AI Agent" cmd /k "cd /d "%AGENT%" && .venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port %AGENT_PORT%"

REM Give the servers a few seconds, then open the app
timeout /t 6 /nobreak >nul
start "" http://localhost:5173

echo.
echo  Frontend:  http://localhost:5173
echo  Backend:   http://127.0.0.1:8000/api/docs/
if "%START_AGENT%"=="1" echo  AI agent:  http://127.0.0.1:%AGENT_PORT%/docs
echo  Admin:     hello@admin.com / admin@123
echo  Demo:      jordan.reyes@powerpioneer.local / Password@123  (if seeded by seed_data)
echo.
echo  To stop: close the "ShiftGuard ..." server windows.
echo.
pause

endlocal
goto :eof

REM ------------------------------------------------------------
REM  :kill_port <port>
REM  Force-kills every process (and its child tree) LISTENING on <port>.
REM  Matches ":<port> " so e.g. 8000 does not also hit 80001.
REM ------------------------------------------------------------
:kill_port
set "KP_FOUND=0"
for /f "tokens=4,5" %%a in ('netstat -ano ^| findstr /c:":%~1 " ^| findstr /c:"LISTENING"') do (
    if not "%%b"=="0" (
        set "KP_FOUND=1"
        echo Port %~1 in use by PID %%b - stopping it...
        taskkill /F /T /PID %%b >nul 2>nul
    )
)
if "%KP_FOUND%"=="0" echo Port %~1 is free.
exit /b 0
