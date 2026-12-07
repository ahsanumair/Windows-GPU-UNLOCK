<#
.SYNOPSIS
    Builds the Windows Installer (.exe) for the Windows GPU Unlock Utility.
.DESCRIPTION
    1. Generates the multi-resolution application icon and Inno Setup wizard banners.
    2. Compiles the zero-dependency native Windows GUI launcher (GpuUnlockUtility.exe)
       using the built-in .NET Framework C# compiler (csc.exe).
    3. Compiles the Inno Setup 6 installer script (GpuUnlockUtility.iss) into a
       self-contained Windows Setup executable and writes its SHA-256 checksum file.
    4. Packages windows-collector-only.zip via tools\package-collector.py and writes
       its SHA-256 checksum file.
    5. Updates SHA-256 checksums in README.md inside OutputDir if present.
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
$adminManifest = Join-Path $installerDir 'launcher\GpuUnlockLauncher.admin.manifest'
$userManifest = Join-Path $installerDir 'launcher\GpuUnlockLauncher.user.manifest'
$launcherExe = Join-Path $buildDir 'GpuUnlockUtility.exe'
$userLauncherExe = Join-Path $buildDir 'GpuUnlockUtilityUser.exe'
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
    Write-Host "[1/5] Generating icon and wizard banners..." -ForegroundColor Cyan
    & $pythonCmd.Source -I $iconScript
    if ($LASTEXITCODE -ne 0) {
        throw "Icon generation failed with exit code $LASTEXITCODE."
    }
}
else {
    Write-Host "[1/5] Using existing icon and banner assets in $assetsDir" -ForegroundColor DarkGray
}

# --- Step 2: Compile native GUI launchers ---
Write-Host "[2/5] Compiling native Windows launchers (GpuUnlockUtility.exe & GpuUnlockUtilityUser.exe)..." -ForegroundColor Cyan
$cscCandidates = @(
    'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe',
    'C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe'
)
$cscExe = $cscCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $cscExe) {
    throw "Could not find .NET Framework csc.exe to compile GpuUnlockLauncher.cs."
}

$cscAdminArgs = @(
    '/nologo',
    '/target:winexe',
    '/platform:anycpu',
    '/optimize+',
    "/win32icon:$iconFile",
    "/win32manifest:$adminManifest",
    "/out:$launcherExe",
    '/reference:System.dll',
    '/reference:System.Windows.Forms.dll',
    $launcherCs
)
& $cscExe @cscAdminArgs
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $launcherExe)) {
    throw "Failed to compile GpuUnlockUtility.exe (exit code $LASTEXITCODE)."
}

$cscUserArgs = @(
    '/nologo',
    '/target:winexe',
    '/platform:anycpu',
    '/optimize+',
    '/define:USER_MODE_DEFAULT',
    "/win32icon:$iconFile",
    "/win32manifest:$userManifest",
    "/out:$userLauncherExe",
    '/reference:System.dll',
    '/reference:System.Windows.Forms.dll',
    $launcherCs
)
& $cscExe @cscUserArgs
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $userLauncherExe)) {
    throw "Failed to compile GpuUnlockUtilityUser.exe (exit code $LASTEXITCODE)."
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

Write-Host "[3/5] Compiling Inno Setup installer (v$Version)..." -ForegroundColor Cyan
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

Write-Host "[4/5] Generating installer SHA-256 checksum..." -ForegroundColor Cyan
$hash = (Get-FileHash -LiteralPath $setupPath -Algorithm SHA256).Hash.ToLowerInvariant()
$shaFile = Join-Path $OutputDir "Windows-GPU-Unlock-Utility-Setup-$Version.sha256"
Set-Content -LiteralPath $shaFile -Value "$hash  $setupName" -Encoding ascii

# --- Step 5: Package standalone collector ZIP & SHA-256 ---
Write-Host "[5/5] Packaging windows-collector-only.zip and generating SHA-256..." -ForegroundColor Cyan
$collectorScript = Join-Path $repoRoot 'tools\package-collector.py'
$collectorName = 'windows-collector-only.zip'
$collectorPath = Join-Path $OutputDir $collectorName
$collectorShaFile = Join-Path $OutputDir 'windows-collector-only.sha256'

$pythonCmd = Get-Command python -ErrorAction SilentlyContinue
if (-not $pythonCmd) {
    throw "Python 3 is required to package $collectorName via tools\package-collector.py."
}
if (Test-Path -LiteralPath $collectorPath) {
    Remove-Item -LiteralPath $collectorPath -Force
}
& $pythonCmd.Source -I $collectorScript --output $collectorPath | Out-Null
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $collectorPath)) {
    throw "Failed to package $collectorName (exit code $LASTEXITCODE)."
}

$collectorHash = (Get-FileHash -LiteralPath $collectorPath -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -LiteralPath $collectorShaFile -Value "$collectorHash  $collectorName" -Encoding ascii

# --- Update README.md in OutputDir if present ---
$readmePath = Join-Path $OutputDir 'README.md'
if (Test-Path -LiteralPath $readmePath) {
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $readmeContent = [System.IO.File]::ReadAllText($readmePath, $utf8NoBom)
    $updatedReadme = $readmeContent
    $updatedReadme = [regex]::Replace(
        $updatedReadme,
        '(?im)(\|\s*`Windows-GPU-Unlock-Utility-Setup-[^`]+\.exe`\s*\|[^|]+\|\s*`)[0-9a-f]{64}(`\s*\|)',
        "`${1}$hash`${2}"
    )
    $updatedReadme = [regex]::Replace(
        $updatedReadme,
        '(?im)(\|\s*`windows-collector-only\.zip`\s*\|[^|]+\|\s*`)[0-9a-f]{64}(`\s*\|)',
        "`${1}$collectorHash`${2}"
    )
    $updatedReadme = [regex]::Replace(
        $updatedReadme,
        '(?i)(Confirm the output matches:\r?\n```text\r?\n)[0-9a-f]{64}(\r?\n```)',
        "`${1}$hash`${2}"
    )
    if ($updatedReadme -ne $readmeContent) {
        [System.IO.File]::WriteAllText($readmePath, $updatedReadme, $utf8NoBom)
        Write-Host "Updated SHA-256 checksums in $readmePath" -ForegroundColor DarkGray
    }
}

$sizeMB = [math]::Round((Get-Item -LiteralPath $setupPath).Length / 1MB, 2)
$collectorSizeKB = [math]::Round((Get-Item -LiteralPath $collectorPath).Length / 1KB, 1)
Write-Host ""
Write-Host "Installer build complete!" -ForegroundColor Green
Write-Host "  Installer : $setupPath ($sizeMB MB)" -ForegroundColor White
Write-Host "  SHA-256   : $hash" -ForegroundColor White
Write-Host "  Checksum  : $shaFile" -ForegroundColor White
Write-Host "  Collector : $collectorPath ($collectorSizeKB KB)" -ForegroundColor White
Write-Host "  SHA-256   : $collectorHash" -ForegroundColor White
Write-Host "  Checksum  : $collectorShaFile" -ForegroundColor White
