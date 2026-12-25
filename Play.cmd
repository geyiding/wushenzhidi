@echo off
setlocal
pushd "%~dp0"
powershell.exe -NoProfile -NonInteractive -Command "& { $ErrorActionPreference='Stop'; $config=Join-Path $HOME '.taptap-maker/runtime/installation.json'; $runtime=(Get-Content -LiteralPath $config -Encoding UTF8 -Raw | ConvertFrom-Json).executable; if (!(Test-Path -LiteralPath $runtime)) { throw 'UrhoXRuntime not found' }; $params=@('main.lua',('-tapcode_dir='+$PWD.Path),'-skip_login','-p=Res','-w','-width=1280','-height=720'); if ($env:WS_LOCAL_SMOKE -eq '1') { $params+=@('-validate','-validate-frames=52','-validate-timeout=30','-nosound',('-validate-output='+$PWD.Path+'/.tmp/launcher.json'),('-screenshot='+$PWD.Path+'/.tmp/launcher.png'),'-screenshot-frame=45') }; & $runtime @params | Out-Host; exit $LASTEXITCODE }"
set "result=%ERRORLEVEL%"
popd
if not "%result%"=="0" pause
exit /b %result%
