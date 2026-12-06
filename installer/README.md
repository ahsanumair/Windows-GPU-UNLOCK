# Windows GPU UNLOCK Utility — Windows Installer

This directory contains the Inno Setup 6 packaging pipeline for building a self-contained Windows Setup executable (`Windows-GPU-UNLOCK-Utility-Setup-<version>.exe`) for the **Windows GPU UNLOCK Management & Deployment Utility**.

## What the Installer Includes

- **Native GUI Launcher (`GpuUnlockUtility.exe`)**: Launches the WPF Management Utility without a flashing console window, requests Administrator elevation cleanly via UAC (with automatic fallback prompt to Standard User Mode if cancelled), and provides the application icon.
- **CLI Command (`gpu-unlock`)**: Optional System `PATH` integration so you can run `gpu-unlock -Cli -Action Audit` (or `gpu-unlock` to open the GUI) from any terminal.
- **Start Menu & Desktop Shortcuts**:
  - *Windows GPU UNLOCK Utility* (Administrator mode)
  - *Windows GPU UNLOCK Utility (User Mode)* (Read-only diagnostics without UAC)
  - *Management Utility Guide* and *Uninstall* entries
- **Selectable Components**:
  - **Core Utility & Pre-Compiled Bootloader** *(required)*: `tools/`, `release/`, `unlock/`, `research/`, `internal-boot/`, `docs/`, licenses, and root notices.
  - **EDK2 / UEFI Build Dependencies** *(default on)*: `deps/` headers required to compile custom local machine profiles and diagnostic probes.
  - **GPU Compute Benchmark Suite** *(default on)*: `benchmark/` tools for verifying tensor throughput uplift.
- **Writable Runtime Folders**: Automatically provisions `assets/`, `diagnostics/`, `synthetic-captures/`, `internal-boot/boot/build/`, and `research/profile/local/` with `Users: Modify` permissions so both Standard User and Administrator modes work cleanly under `Program Files`.
- **Clean Uninstallation**: Removes installed files, shortcuts, temporary build caches, and the System `PATH` entry cleanly.
- **No Private/Proprietary Blobs Bundled**: Local `assets/*.bin`, private profiles, and build outputs are explicitly excluded.

## Prerequisites to Build the Installer

- **Windows 10 / 11 (64-bit)**
- **Inno Setup 6** (`winget install JRSoftware.InnoSetup`)
- **Python 3.8+** (for generating the multi-resolution `.ico` and wizard `.bmp` assets; standard library only)
- **.NET Framework 4.x `csc.exe`** (built into Windows)

## Building the Installer

From the repository root in PowerShell:

```powershell
.\installer\build-installer.ps1
```

Or specify a custom version and output directory:

```powershell
.\installer\build-installer.ps1 -Version 0.3.2 -OutputDir .\distributions
```

Outputs:
- `distributions\Windows-GPU-UNLOCK-Utility-Setup-<version>.exe`
- `distributions\Windows-GPU-UNLOCK-Utility-Setup-<version>.sha256`

## Silent Installation (Enterprise / Automated)

The generated Inno Setup installer supports standard unattended switches:

```powershell
.\Windows-GPU-UNLOCK-Utility-Setup-0.3.2.exe /VERYSILENT /NORESTART
```
