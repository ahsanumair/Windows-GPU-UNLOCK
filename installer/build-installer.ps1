<#
.SYNOPSIS
    Builds the Windows Installer (.exe) for the Windows GPU Unlock Utility.
.DESCRIPTION
    1. Generates the multi-resolution application icon and Inno Setup wizard banners.
    2. Compiles the zero-dependency native Windows GUI launcher (GpuUnlockUtility.exe)
       using the built-in .NET Framework C# compiler (csc.exe).
    3. Compiles the Inno Setup 6 installer script (GpuUnlockUtility.iss) into a
       self-contained Windows Setup executable and writes its SHA-256 checksum file.
.PARAMETER Version
    Semantic version string embedded in the installer metadata and filename.
.PARAMETER OutputDir
    Directory where the final setup .exe and .sha256 files are written.
    Defaults to <RepoRoot>\distributions.
.PARAMETER IsccPath
    Optional explicit path to Inno Setup 6 ISCC.exe.
.PARAMETER SkipIconGeneration
    Reuse existing files in installer\assets\ instead of regenerating them.
#>
[CmdletBinding()]
param(
    [string]$Version = '0.3.2',
    [string]$OutputDir,
    [string]$IsccPath,
    [switch]$SkipIconGeneration
)

$ErrorActionPreference = 'Stop'

$installerDir = $PSScriptRoot
$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $installerDir '..'))
$assetsDir = Join-Path $installerDir 'assets'
$buildDir = Join-Path $installerDir 'build'
$launcherCs = Join-Path $installerDir 'launcher\GpuUnlockLauncher.cs'
$launcherExe = Join-Path $buildDir 'GpuUnlockUtility.exe'
$iconFile = Join-Path $assetsDir 'gpu-unlock.ico'
$issFile = Join-Path $installerDir 'GpuUnlockUtility.iss'

if (-not $OutputDir) {
    $OutputDir = Join-Path $repoRoot 'distributions'
}
$OutputDir = [System.IO.Path]::GetFullPath($OutputDir)

New-Item -ItemType Directory -Path $buildDir -Force | Out-Null
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

# --- Step 1: Generate icon & wizard banner assets ---
if (-not $SkipIconGeneration -or -not (Test-Path -LiteralPath $iconFile)) {
    $iconScript = Join-Path $installerDir 'generate_icon.py'
    $pythonCmd = Get-Command python -ErrorAction SilentlyContinue
    if (-not $pythonCmd) {
        throw "Python 3 is required to generate installer icons. Install Python or pass -SkipIconGeneration with pre-generated assets."
    }
    Write-Host "[1/4] Generating icon and wizard banners..." -ForegroundColor Cyan
    & $pythonCmd.Source -I $iconScript
    if ($LASTEXITCODE -ne 0) {
        throw "Icon generation failed with exit code $LASTEXITCODE."
    }
}
else {
    Write-Host "[1/4] Using existing icon and banner assets in $assetsDir" -ForegroundColor DarkGray
}

# --- Step 2: Compile native GUI launcher ---
Write-Host "[2/4] Compiling native Windows launcher (GpuUnlockUtility.exe)..." -ForegroundColor Cyan
$cscCandidates = @(
    'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe',
    'C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe'
)
$cscExe = $cscCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $cscExe) {
    throw "Could not find .NET Framework csc.exe to compile GpuUnlockLauncher.cs."
}

$cscArgs = @(
    '/nologo',
    '/target:winexe',
    '/platform:anycpu',
    '/optimize+',
    "/win32icon:$iconFile",
    "/out:$launcherExe",
    '/reference:System.dll',
    '/reference:System.Windows.Forms.dll',
    $launcherCs
)
& $cscExe @cscArgs
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $launcherExe)) {
    throw "Failed to compile GpuUnlockLauncher.cs (exit code $LASTEXITCODE)."
}

# --- Step 3: Locate Inno Setup 6 compiler ---
if (-not $IsccPath) {
    $cmdIscc = Get-Command iscc.exe -ErrorAction SilentlyContinue
    if ($cmdIscc) {
        $IsccPath = $cmdIscc.Source
    }
    else {
        $isccCandidates = @(
            'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
            'C:\Program Files\Inno Setup 6\ISCC.exe',
            (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
        )
        $IsccPath = $isccCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    }
}

if (-not $IsccPath -or -not (Test-Path -LiteralPath $IsccPath)) {
    throw "Inno Setup 6 (ISCC.exe) was not found. Install Inno Setup 6 (e.g. 'winget install JRSoftware.InnoSetup') or pass -IsccPath."
}

Write-Host "[3/4] Compiling Inno Setup installer (v$Version)..." -ForegroundColor Cyan
& $IsccPath `
    "/DAppVersion=$Version" `
    "/DOutputDirPath=$OutputDir" `
    $issFile
if ($LASTEXITCODE -ne 0) {
    throw "Inno Setup compilation failed with exit code $LASTEXITCODE."
}

# --- Step 4: Generate SHA-256 checksum ---
$setupName = "Windows-GPU-Unlock-Utility-Setup-$Version.exe"
$setupPath = Join-Path $OutputDir $setupName
if (-not (Test-Path -LiteralPath $setupPath)) {
    throw "Expected installer executable was not created at $setupPath"
}

Write-Host "[4/4] Generating SHA-256 checksum..." -ForegroundColor Cyan
$hash = (Get-FileHash -LiteralPath $setupPath -Algorithm SHA256).Hash.ToLowerInvariant()
$shaFile = Join-Path $OutputDir "Windows-GPU-Unlock-Utility-Setup-$Version.sha256"
Set-Content -LiteralPath $shaFile -Value "$hash  $setupName" -Encoding ascii

$sizeMB = [math]::Round((Get-Item -LiteralPath $setupPath).Length / 1MB, 2)
Write-Host ""
Write-Host "Installer build complete!" -ForegroundColor Green
Write-Host "  Installer : $setupPath ($sizeMB MB)" -ForegroundColor White
Write-Host "  SHA-256   : $hash" -ForegroundColor White
Write-Host "  Checksum  : $shaFile" -ForegroundColor White
