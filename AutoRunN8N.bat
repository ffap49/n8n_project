@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
cls

:: 路徑參數
set "NGROK_EXE=C:\Users\micha\ngrok\ngrok.exe"
set "NGROK_LOG=%TEMP%\ngrok_launcher.log"
set "NGROK_API_URL=http://127.0.0.1:4040/api/tunnels"
set "ENV_FILE=C:\Users\micha\n8n_project\.env"
set "TMP_NGROK_URL_FILE=.n8n_ngrok_url.txt"
set "NGROK_URL="

:MENU
echo ===============================
echo AutoRun N8N Menu
echo ===============================
echo 1. Kill existing ngrok process
echo 2. Launch new ngrok
echo 3. Get new public URL
echo 4. Write .env file
echo 5. Start Docker Compose
echo 6. Run full setup (1-5)
echo 7. Check .env content
echo 8. Test webhook endpoint
echo 0. Exit
echo ===============================
set /p choice="Select an option: "

if "%choice%"=="1" (
  taskkill /F /IM ngrok.exe
  goto MENU
)
if "%choice%"=="2" (
  start "" "%NGROK_EXE%" http 5678 --log "%NGROK_LOG%"
  goto MENU
)
if "%choice%"=="3" (
if "%choice%"=="3" call :GET_NGROK_URL & goto MENU

:GET_NGROK_URL
echo === Step 3: Get new public URL from ngrok ===

REM Wait 5 seconds for ngrok to initialize
echo Waiting 5 seconds for ngrok to initialize...
timeout /t 5 >nul

setlocal EnableDelayedExpansion
set NGROK_URL=

REM Try up to 3 times
for /L %%i in (1,1,3) do (
    echo Attempt %%i to get public URL...

    for /f "delims=" %%j in ('powershell -Command "(Invoke-RestMethod %NGROK_API_URL%).tunnels[0].public_url"') do (
        set "NGROK_URL=%%j"
    )

    if not "!NGROK_URL!"=="" (
        echo Public URL found: !NGROK_URL!
        echo !NGROK_URL! > .n8n_ngrok_url.txt
        endlocal
        exit /b
    )

    echo Not ready yet. Waiting 10 seconds before next try...
    timeout /t 10 >nul
)

echo Failed to retrieve ngrok public URL after waiting.
endlocal
exit /b
   goto MENU
)
if "%choice%"=="4" (
  echo Step 4: Update .env with WEBHOOK_TUNNEL_URL and WEBHOOK_URL
  REM Use delayed expansion consistently
  setlocal EnableDelayedExpansion 
  set NGROK_URL=
  REM Re-load NGROK_URL from temp file
  if exist .n8n_ngrok_url.txt (
    set /p NGROK_URL=<.n8n_ngrok_url.txt
  ) else (
    echo ERROR: Missing .n8n_ngrok_url.txt. Please run Step 3 first.
    goto MENU
  )


  if not "!NGROK_URL!"=="" (
    echo Replacing values in .env file...

    powershell -Command ^
      "$envFile = '%ENV_FILE%';" ^
      "$lines = Get-Content $envFile;" ^
      "$newLines = @();" ^
      "foreach ($line in $lines) {" ^
      "  if ($line -match '^WEBHOOK_TUNNEL_URL=') { $newLines += 'WEBHOOK_TUNNEL_URL=' + '!NGROK_URL!' }" ^
      "  elseif ($line -match '^WEBHOOK_URL=') { $newLines += 'WEBHOOK_URL=' + '!NGROK_URL!' }" ^
      "  else { $newLines += $line }" ^
      "};" ^
      "if (-not ($newLines -match '^WEBHOOK_TUNNEL_URL=')) { $newLines += 'WEBHOOK_TUNNEL_URL=' + '!NGROK_URL!' };" ^
      "if (-not ($newLines -match '^WEBHOOK_URL=')) { $newLines += 'WEBHOOK_URL=' + '!NGROK_URL!' };" ^
      "$newLines | Set-Content $envFile -Encoding UTF8"

    echo %ENV_FILE% updated successfully.
  ) else (
    echo ERROR: NGROK_URL is empty after reload.
  )
  endlocal
  goto MENU
)
if "%choice%"=="5" (
  cd /d C:\Users\micha\docker_n8n
  echo shutdown docker
  docker compose down

  echo wait for 10 sec to restart
  timeout /t 10 /nobreak >nul

  echo startup docker
  docker compose up -d
  goto MENU
)
if "%choice%"=="6" (
  taskkill /F /IM ngrok.exe
  start "" "C:\Users\micha\ngrok\ngrok.exe" http 5678 --log "%TEMP%\ngrok_launcher.log"
  timeout /t 2 >nul
  for /f "delims=" %%i in ('curl -s http://127.0.0.1:4040/api/tunnels ^| findstr "public_url"') do set "NGROK_URL=%%i"
  set NGROK_URL=%NGROK_URL:~26,-2%
  echo WEBHOOK_TUNNEL_URL=%NGROK_URL%> .env
  docker compose up -d
  echo Setup complete.
  goto MENU
)
if "%choice%"=="7" (
  type %ENV_FILE%
  goto MENU
)
if "%choice%"=="8" (
  curl %NGROK_URL%
  goto MENU
)
if "%choice%"=="0" (
  exit
)

echo Invalid choice.
goto MENU


