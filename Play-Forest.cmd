@echo off
setlocal
set "WS_TRIAL=forest"
if "%~1"=="maps" set "WS_TRIAL=maps"
pushd "%~dp0"
powershell.exe -NoProfile -NonInteractive -Command "& { $ErrorActionPreference='Stop'; $config=Join-Path $HOME '.taptap-maker/runtime/installation.json'; $runtime=(Get-Content -LiteralPath $config -Encoding UTF8 -Raw | ConvertFrom-Json).executable; if (!(Test-Path -LiteralPath $runtime)) { throw 'UrhoXRuntime not found' }; $params=@((Join-Path $PWD 'qa/forest_trial.lua'),('-tapcode_dir='+$PWD.Path),'-skip_login','-p=Res','-w',('-route='+$env:WS_TRIAL),'-width=1280','-height=720'); if ($env:WS_LOCAL_SMOKE -eq '1') { New-Item -Path '.tmp' -ItemType Directory -Force | Out-Null; $params+=@('-validate','-validate-frames=85','-validate-timeout=30','-nosound',('-validate-output='+$PWD.Path+'/.tmp/'+$env:WS_TRIAL+'_trial.json'),('-screenshot='+$PWD.Path+'/.tmp/'+$env:WS_TRIAL+'_trial.png'),'-screenshot-frame=78') }; & $runtime @params | Out-Host; exit $LASTEXITCODE }"
set "result=%ERRORLEVEL%"
popd
if not "%result%"=="0" if not "%WS_LOCAL_SMOKE%"=="1" pause
exit /b %result%
