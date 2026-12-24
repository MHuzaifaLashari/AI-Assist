$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$python = ".\.venv\Scripts\python.exe"
if (!(Test-Path -LiteralPath ".env")) {
    & $python -c "from pathlib import Path; import secrets; Path('.env').open('x',encoding='utf8').write(Path('.env.example').read_text().replace('SECRET_KEY=', 'SECRET_KEY='+secrets.token_hex(32)))"
    if ($LASTEXITCODE) { throw "Could not create .env" }
}
& $python -m flask --app run db upgrade
if ($LASTEXITCODE) { throw "Migration failed" }
& $python -c "from run import app; from app.models import User; app.app_context().push(); print('Database ready'); exit(0 if User.query.filter_by(role='admin').first() else 2)"
if ($LASTEXITCODE -eq 2) {
    & $python -m flask --app run create-user admin
    if ($LASTEXITCODE) { throw "Could not create administrator" }
} elseif ($LASTEXITCODE) { throw "Database check failed" }