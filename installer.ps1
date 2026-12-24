$ErrorActionPreference="Stop"
Set-Location $PSScriptRoot
Add-Type -AssemblyName System.IO.Compression.FileSystem
$source=Join-Path $PWD 'dist\AI Assist'
$zip=Join-Path $PWD 'build\payload.zip'
if(Get-ChildItem $source -Recurse -Force -File | Where-Object { $_.Name -match '^\.env|\.db$|admin-login|\.log$' }){throw 'Unexpected data file'}
if(Test-Path -LiteralPath $zip){Remove-Item -LiteralPath $zip}
[System.IO.Compression.ZipFile]::CreateFromDirectory($source,$zip,[System.IO.Compression.CompressionLevel]::Fastest,$false)
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /platform:x64 /win32icon:assist.ico /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll /resource:build\payload.zip,payload.zip '/out:..\AI Assist Setup.exe' Setup.cs
if ($LASTEXITCODE){throw 'Installer build failed'}
Get-Item '..\AI Assist Setup.exe' | Select-Object FullName,Length
