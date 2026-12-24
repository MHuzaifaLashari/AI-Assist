$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if (!(Test-Path -LiteralPath ".venv\Scripts\python.exe")) {
    if (Get-Command uv -ErrorAction SilentlyContinue) {
        $env:UV_CACHE_DIR = "$PWD\.cache"
        $env:UV_PYTHON_INSTALL_DIR = "$PWD\.python"
        uv venv --python 3.12
        if ($LASTEXITCODE) { throw "Python setup failed" }
        uv pip install -r requirements-lock.txt
    } else {
        py -3.12 -m venv .venv
        if ($LASTEXITCODE) { throw "Install Python 3.12 or uv" }
        .\.venv\Scripts\python.exe -m pip install -r requirements-lock.txt
    }
    if ($LASTEXITCODE) { throw "Dependency installation failed" }
}
& .\init_db.ps1
& .\.venv\Scripts\python.exe run.py