@echo off
setlocal EnableExtensions EnableDelayedExpansion

cd /d "%~dp0"

set "MODELS=qwen3.5:latest gemma4:latest"
set "COMPOSE_FILES=-f deploy-compose.yml -f deploy-compose.local.yml"
set "OLLAMA_EXE="

echo.
echo LibreChat Windows installer
echo.

if not exist ".env" (
  echo [ERROR] .env file is missing.
  echo Copy or prepare .env before running this installer.
  goto :fail
)

if not exist "librechat.yaml" (
  echo [ERROR] librechat.yaml file is missing.
  echo This package expects the customized LibreChat config in the repo root.
  goto :fail
)

call :detect_compose
call :detect_ollama
call :check_docker
call :check_ollama
call :ensure_models

echo [4/5] Starting LibreChat stack...
%COMPOSE_CMD% %COMPOSE_FILES% up -d
if errorlevel 1 (
  echo [ERROR] Failed to start Docker services.
  goto :fail
)

echo [5/5] Done.
echo.
echo LibreChat is starting.
echo URL:
echo   http://localhost
echo   http://localhost:3080
echo.
echo Useful commands:
echo   %COMPOSE_CMD% %COMPOSE_FILES% logs -f api
echo   %COMPOSE_CMD% %COMPOSE_FILES% down
echo.
echo Before public deployment, replace default secrets in .env:
echo   JWT_SECRET
echo   JWT_REFRESH_SECRET
echo   CREDS_KEY
echo   CREDS_IV
echo.
exit /b 0

:detect_compose
docker compose version >nul 2>nul
if errorlevel 1 (
  docker-compose version >nul 2>nul
  if errorlevel 1 (
    echo [ERROR] Docker Compose was not found.
    echo Install Docker Desktop and make sure "docker compose" works.
    goto :fail
  )
  set "COMPOSE_CMD=docker-compose"
) else (
  set "COMPOSE_CMD=docker compose"
)
exit /b 0

:detect_ollama
where ollama >nul 2>nul
if not errorlevel 1 (
  for /f "delims=" %%I in ('where ollama') do (
    set "OLLAMA_EXE=%%I"
    goto :detect_ollama_done
  )
)
if exist "%LocalAppData%\Programs\Ollama\ollama.exe" (
  set "OLLAMA_EXE=%LocalAppData%\Programs\Ollama\ollama.exe"
  goto :detect_ollama_done
)
echo [ERROR] Ollama was not found.
echo Install Ollama first: https://ollama.com/download/windows
goto :fail

:detect_ollama_done
exit /b 0

:check_docker
echo [1/5] Checking Docker...
docker info >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Docker Desktop is not running or Docker is not reachable.
  echo Start Docker Desktop and run this installer again.
  goto :fail
)
exit /b 0

:check_ollama
echo [2/5] Checking Ollama...
curl -fsS http://127.0.0.1:11434/api/tags >nul 2>nul
if not errorlevel 1 exit /b 0

if exist "%LocalAppData%\Programs\Ollama\ollama app.exe" (
  echo Ollama is installed but not responding. Trying to start the app...
  start "" "%LocalAppData%\Programs\Ollama\ollama app.exe"
  timeout /t 5 >nul
  curl -fsS http://127.0.0.1:11434/api/tags >nul 2>nul
  if not errorlevel 1 exit /b 0
)

echo [ERROR] Ollama is not responding on http://127.0.0.1:11434
echo Start Ollama and run this installer again.
goto :fail

:ensure_models
echo [3/5] Ensuring Ollama models...
for %%M in (%MODELS%) do (
  call :ensure_model "%%~M"
)
exit /b 0

:ensure_model
set "MODEL=%~1"
"%OLLAMA_EXE%" list | findstr /i /c:%MODEL% >nul 2>nul
if errorlevel 1 (
  echo Pulling %MODEL% ...
  "%OLLAMA_EXE%" pull %MODEL%
  if errorlevel 1 (
    echo [ERROR] Failed to pull %MODEL%
    goto :fail
  )
) else (
  echo %MODEL% already exists.
)
exit /b 0

:fail
echo.
pause
exit /b 1
