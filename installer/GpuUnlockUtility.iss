; =============================================================================
; Windows GPU UNLOCK - Management & Deployment Utility
; Inno Setup 6 Installer Script
; =============================================================================

#ifndef AppName
  #define AppName "Windows GPU UNLOCK Utility"
#endif
#ifndef AppVersion
  #define AppVersion "0.3.2"
#endif
#ifndef AppPublisher
  #define AppPublisher "Windows GPU UNLOCK Contributors"
#endif
#ifndef AppURL
  #define AppURL "https://github.com/ahsanumair/Windows-GPU-UNLOCK"
#endif
#ifndef RepoRoot
  #define RepoRoot ".."
#endif
#ifndef StagingDir
  #define StagingDir "build"
#endif
#ifndef OutputDirPath
  #define OutputDirPath "..\distributions"
#endif

#define CommonExcludes "*.pyc,*.pyo,__pycache__\,build\,*.obj,*.map,*.pdb,*.bin,*.BIN,*.exe,*.dll,local-config.json,platform-config.h,generated.h,profile-local.h,state.json,headless-state.json*,registration.local.json,r2-registration.local.json,headless-registration.local.json,local\,results\,packages\,downloads\,build-manifest.json*,runtime-verification.json,packages-manifest.json"

[Setup]
AppId={{8E7C4B9A-3F1D-4D6E-9A52-6C1F8B4E2091}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}/issues
AppUpdatesURL={#AppURL}/releases
DefaultDirName={autopf}\Windows GPU UNLOCK
DefaultGroupName=Windows GPU UNLOCK
AllowNoIcons=yes
LicenseFile={#RepoRoot}\LICENSE
OutputDir={#OutputDirPath}
OutputBaseFilename=Windows-GPU-UNLOCK-Utility-Setup-{#AppVersion}
SetupIconFile=assets\gpu-unlock.ico
UninstallDisplayIcon={app}\GpuUnlockUtility.exe
UninstallDisplayName={#AppName}
WizardStyle=modern
WizardImageFile=assets\wizard-sidebar.bmp
WizardSmallImageFile=assets\wizard-small.bmp
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
PrivilegesRequired=admin
Compression=lzma2/ultra64
SolidCompression=yes
ChangesEnvironment=yes
DisableProgramGroupPage=auto
ShowLanguageDialog=no
VersionInfoVersion={#AppVersion}.0
VersionInfoProductName={#AppName}
VersionInfoDescription={#AppName} Installer

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Types]
Name: "full"; Description: "Full installation (Recommended)"
Name: "compact"; Description: "Core utility only (no local UEFI build headers or benchmarks)"
Name: "custom"; Description: "Custom installation"; Flags: iscustom

[Components]
Name: "core"; Description: "Core Management Utility, Pre-Compiled Bootloader & Documentation"; Types: full compact custom; Flags: fixed
Name: "builddeps"; Description: "EDK2 / UEFI Build Dependencies (required for compiling custom local profiles)"; Types: full
Name: "benchmark"; Description: "GPU Compute Benchmark Suite (cuBLAS / Tensor verification tools)"; Types: full

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "addtopath"; Description: "Add 'gpu-unlock' CLI command to System PATH"; GroupDescription: "Command-Line Integration:"

[Dirs]
; Grant Users modify permissions on runtime data/output folders so both
; Standard User mode and Administrator mode can write safely under Program Files.
Name: "{app}\.cache"; Permissions: users-modify
Name: "{app}\assets"; Permissions: users-modify
Name: "{app}\diagnostics"; Permissions: users-modify
Name: "{app}\synthetic-captures"; Permissions: users-modify
Name: "{app}\internal-boot\boot\build"; Permissions: users-modify
Name: "{app}\research\profile\local"; Permissions: users-modify

[Files]
; Native GUI launcher & CLI shim
Source: "{#StagingDir}\GpuUnlockUtility.exe"; DestDir: "{app}"; Components: core; Flags: ignoreversion
Source: "bin\gpu-unlock.cmd"; DestDir: "{app}\bin"; Components: core; Flags: ignoreversion
Source: "assets\gpu-unlock.ico"; DestDir: "{app}\assets-ui"; Components: core; Flags: ignoreversion

; Root documentation, licensing, and shared runtime source
Source: "{#RepoRoot}\LICENSE"; DestDir: "{app}"; Components: core; Flags: ignoreversion
Source: "{#RepoRoot}\THIRD_PARTY_NOTICES.md"; DestDir: "{app}"; Components: core; Flags: ignoreversion
Source: "{#RepoRoot}\CHANGES.md"; DestDir: "{app}"; Components: core; Flags: ignoreversion
Source: "{#RepoRoot}\README.md"; DestDir: "{app}"; Components: core; Flags: ignoreversion
Source: "{#RepoRoot}\SOURCE-MANIFEST.json"; DestDir: "{app}"; Components: core; Flags: ignoreversion
Source: "{#RepoRoot}\efi_runtime.c"; DestDir: "{app}"; Components: core; Flags: ignoreversion
Source: "{#RepoRoot}\LICENSES\*"; DestDir: "{app}\LICENSES"; Components: core; Flags: ignoreversion recursesubdirs createallsubdirs

; Management utility, launchers, and helper tools
Source: "{#RepoRoot}\tools\*"; DestDir: "{app}\tools"; Components: core; Excludes: "{#CommonExcludes}"; Flags: ignoreversion recursesubdirs createallsubdirs

; Pre-compiled release bootloader & provenance
Source: "{#RepoRoot}\release\*"; DestDir: "{app}\release"; Components: core; Flags: ignoreversion recursesubdirs createallsubdirs

; Unlock core & firmware asset manifest (unlock\assets.json)
Source: "{#RepoRoot}\unlock\*"; DestDir: "{app}\unlock"; Components: core; Excludes: "{#CommonExcludes}"; Flags: ignoreversion recursesubdirs createallsubdirs

; Internal boot & headless management scripts
Source: "{#RepoRoot}\internal-boot\*"; DestDir: "{app}\internal-boot"; Components: core; Excludes: "{#CommonExcludes}"; Flags: ignoreversion recursesubdirs createallsubdirs

; Offline compatibility checker, profile generator & headless build scripts
Source: "{#RepoRoot}\research\*"; DestDir: "{app}\research"; Components: core; Excludes: "{#CommonExcludes}"; Flags: ignoreversion recursesubdirs createallsubdirs

; Documentation
Source: "{#RepoRoot}\docs\*"; DestDir: "{app}\docs"; Components: core; Flags: ignoreversion recursesubdirs createallsubdirs

; Optional: EDK2 / UEFI build dependencies for compiling custom local profiles
Source: "{#RepoRoot}\deps\*"; DestDir: "{app}\deps"; Components: builddeps; Excludes: "{#CommonExcludes}"; Flags: ignoreversion recursesubdirs createallsubdirs

; Optional: Compute benchmark suite
Source: "{#RepoRoot}\benchmark\*"; DestDir: "{app}\benchmark"; Components: benchmark; Excludes: "{#CommonExcludes}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\GpuUnlockUtility.exe"; WorkingDir: "{app}"; IconFilename: "{app}\GpuUnlockUtility.exe"; Comment: "Launch Windows GPU UNLOCK Management & Deployment Utility (Administrator)"
Name: "{group}\{#AppName} (User Mode)"; Filename: "{app}\GpuUnlockUtility.exe"; Parameters: "--user"; WorkingDir: "{app}"; IconFilename: "{app}\GpuUnlockUtility.exe"; Comment: "Launch Windows GPU UNLOCK Utility in Read-Only User Mode"
Name: "{group}\Management Utility Guide"; Filename: "{app}\tools\gpu_unlock_utility\README.md"; WorkingDir: "{app}"
Name: "{group}\Open Installation Folder"; Filename: "{app}"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\GpuUnlockUtility.exe"; WorkingDir: "{app}"; IconFilename: "{app}\GpuUnlockUtility.exe"; Tasks: desktopicon; Comment: "Launch Windows GPU UNLOCK Management & Deployment Utility"

[Run]
Filename: "{app}\GpuUnlockUtility.exe"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent unchecked

[UninstallDelete]
Type: filesandordirs; Name: "{app}\.cache"
Type: filesandordirs; Name: "{app}\internal-boot\boot\build"
Type: filesandordirs; Name: "{app}\research\profile\local"
Type: filesandordirs; Name: "{app}\tools\__pycache__"
Type: filesandordirs; Name: "{app}\tools\gpu_unlock_utility\__pycache__"
Type: filesandordirs; Name: "{app}\research\profile\__pycache__"

[Code]
const
  EnvKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment';

function NormalizePathEntry(const S: string): string;
begin
  Result := Lowercase(Trim(S));
  while (Length(Result) > 1) and (Result[Length(Result)] = '\') do
    Delete(Result, Length(Result), 1);
end;

function PathContainsEntry(const PathValue, Entry: string): Boolean;
var
  NormEntry, Rest, Part: string;
  SepPos: Integer;
begin
  Result := False;
  NormEntry := NormalizePathEntry(Entry);
  Rest := PathValue;
  while Rest <> '' do
  begin
    SepPos := Pos(';', Rest);
    if SepPos > 0 then
    begin
      Part := Copy(Rest, 1, SepPos - 1);
      Delete(Rest, 1, SepPos);
    end
    else
    begin
      Part := Rest;
      Rest := '';
    end;
    if NormalizePathEntry(Part) = NormEntry then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

procedure AddToSystemPath(const Entry: string);
var
  CurrentPath, NewPath: string;
begin
  if not RegQueryStringValue(HKEY_LOCAL_MACHINE, EnvKey, 'Path', CurrentPath) then
    CurrentPath := '';

  if PathContainsEntry(CurrentPath, Entry) then
    Exit;

  if (CurrentPath <> '') and (CurrentPath[Length(CurrentPath)] <> ';') then
    NewPath := CurrentPath + ';' + Entry
  else
    NewPath := CurrentPath + Entry;

  RegWriteExpandStringValue(HKEY_LOCAL_MACHINE, EnvKey, 'Path', NewPath);
end;

procedure RemoveFromSystemPath(const Entry: string);
var
  CurrentPath, NewPath, NormEntry, Rest, Part: string;
  SepPos: Integer;
begin
  if not RegQueryStringValue(HKEY_LOCAL_MACHINE, EnvKey, 'Path', CurrentPath) then
    Exit;

  NormEntry := NormalizePathEntry(Entry);
  NewPath := '';
  Rest := CurrentPath;

  while Rest <> '' do
  begin
    SepPos := Pos(';', Rest);
    if SepPos > 0 then
    begin
      Part := Copy(Rest, 1, SepPos - 1);
      Delete(Rest, 1, SepPos);
    end
    else
    begin
      Part := Rest;
      Rest := '';
    end;

    if (Trim(Part) <> '') and (NormalizePathEntry(Part) <> NormEntry) then
    begin
      if NewPath <> '' then
        NewPath := NewPath + ';' + Part
      else
        NewPath := Part;
    end;
  end;

  if NewPath <> CurrentPath then
    RegWriteExpandStringValue(HKEY_LOCAL_MACHINE, EnvKey, 'Path', NewPath);
end;

function CommandExistsOnPath(const ExeName: string): Boolean;
var
  PathEnv, Rest, DirPath: string;
  SepPos: Integer;
begin
  Result := False;
  PathEnv := GetEnv('PATH');
  Rest := PathEnv;
  while Rest <> '' do
  begin
    SepPos := Pos(';', Rest);
    if SepPos > 0 then
    begin
      DirPath := Trim(Copy(Rest, 1, SepPos - 1));
      Delete(Rest, 1, SepPos);
    end
    else
    begin
      DirPath := Trim(Rest);
      Rest := '';
    end;

    if (DirPath <> '') and FileExists(AddBackslash(DirPath) + ExeName) then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo,
  MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: string): string;
var
  S: string;
  HasPython, HasLlvm, HasNvidiaSmi: Boolean;
begin
  S := '';
  if MemoDirInfo <> '' then
    S := S + MemoDirInfo + NewLine + NewLine;
  if MemoTypeInfo <> '' then
    S := S + MemoTypeInfo + NewLine + NewLine;
  if MemoComponentsInfo <> '' then
    S := S + MemoComponentsInfo + NewLine + NewLine;
  if MemoGroupInfo <> '' then
    S := S + MemoGroupInfo + NewLine + NewLine;
  if MemoTasksInfo <> '' then
    S := S + MemoTasksInfo + NewLine + NewLine;

  HasPython := CommandExistsOnPath('python.exe') or CommandExistsOnPath('py.exe');
  HasLlvm := FileExists('C:\Program Files\LLVM\bin\clang.exe') or
             FileExists('C:\TOOLS\LLVM20\bin\clang.exe') or
             CommandExistsOnPath('clang.exe');
  HasNvidiaSmi := FileExists(ExpandConstant('{sys}\nvidia-smi.exe')) or
                  CommandExistsOnPath('nvidia-smi.exe');

  S := S + 'Detected Environment Prerequisites:' + NewLine;
  if HasPython then
    S := S + Space + '[OK] Python 3 detected (offline checker & asset downloader ready)' + NewLine
  else
    S := S + Space + '[Optional] Python 3 not found on PATH (needed for offline checker & asset downloader)' + NewLine;

  if HasNvidiaSmi then
    S := S + Space + '[OK] NVIDIA driver / nvidia-smi detected' + NewLine
  else
    S := S + Space + '[Note] nvidia-smi not found (install official NVIDIA drivers for telemetry)' + NewLine;

  if HasLlvm then
    S := S + Space + '[OK] LLVM / Clang toolchain detected (custom profile builds ready)' + NewLine
  else
    S := S + Space + '[Optional] LLVM / Clang not found (installable in-app via winget for custom builds)' + NewLine;

  Result := S;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    if WizardIsTaskSelected('addtopath') then
      AddToSystemPath(ExpandConstant('{app}\bin'));
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
  begin
    RemoveFromSystemPath(ExpandConstant('{app}\bin'));
  end;
end;
