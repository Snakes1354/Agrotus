# Builds Glow.exe and Glow-Setup.exe into glow\app\out. Runs on Windows.
# Needs the .NET Framework (part of Windows) and Inno Setup 6 for the setup.
param([string]$Version = '1.0.0', [switch]$ExeOnly)
$ErrorActionPreference = 'Stop'

$app = $PSScriptRoot
$glow = Split-Path -Parent $app
$out = Join-Path $app 'out'
New-Item -ItemType Directory -Path $out -Force | Out-Null

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
& $csc /nologo /target:winexe /optimize+ /platform:anycpu "/win32icon:$glow\Glow.ico" `
    "/out:$out\Glow.exe" /reference:System.Windows.Forms.dll "$app\GlowLauncher.cs"
if ($LASTEXITCODE) { throw "csc failed ($LASTEXITCODE)" }
Copy-Item "$glow\Glow.ps1", "$glow\Glow.ico" $out -Force
Write-Host "Built $out\Glow.exe"
if ($ExeOnly) { return }

$iscc = @(
    (Get-Command iscc.exe -ErrorAction SilentlyContinue | ForEach-Object Source)
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup 6 is not installed (https://jrsoftware.org/isdl.php).' }
& $iscc /Q "/DAppVersion=$Version" "/DSourceDir=$out" "/O$out" "$app\Glow.iss"
if ($LASTEXITCODE) { throw "iscc failed ($LASTEXITCODE)" }
Write-Host "Built $out\Glow-Setup.exe"
