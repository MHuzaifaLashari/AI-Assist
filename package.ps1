$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$env:PYINSTALLER_CONFIG_DIR = "$PWD\.cache\pyinstaller"
& .\.venv\Scripts\python.exe -m PyInstaller --noconfirm --onedir --windowed --name "AI Assist" --icon assist.ico --add-data "app/templates:app/templates" --add-data "app/static:app/static" --add-data "config.py:." --collect-all webview --hidden-import webview.platforms.edgechromium --hidden-import webview.platforms.winforms --hidden-import sqlalchemy.dialects.sqlite --exclude-module pytest --exclude-module tkinter --log-level WARN desktop.py
exit $LASTEXITCODE

