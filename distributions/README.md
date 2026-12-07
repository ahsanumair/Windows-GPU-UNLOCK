This release introduces the **Windows Setup Installer** and the all-in-one **GUI & CLI Management & Deployment Utility**, alongside expanded Ampere GPU profile support, offline compatibility analysis, and benchmark improvements since `v0.3.1`.

---

## ✨ What's New

### Windows Setup Installer (`Windows-GPU-UNLOCK-Utility-Setup-0.3.2.exe`)
- **Native GUI Launcher (`GpuUnlockUtility.exe`)**: Launches the WPF Management Utility without a flashing console window, requests Administrator elevation via UAC, and falls back cleanly to Standard User Mode if cancelled.
- **CLI Integration (`gpu-unlock`)**: Optional System `PATH` integration so you can run `gpu-unlock` or `gpu-unlock -Cli -Action Audit` from any terminal.
- **Start Menu & Desktop Shortcuts**: Dedicated Administrator Mode and read-only User Mode shortcuts, plus guide and uninstall entries.
- **Selectable Components**:
  - **Core Utility & Pre-Compiled Bootloader** *(required)*
  - **EDK2 / UEFI Build Dependencies** *(default on)* — headers for compiling custom local profiles and diagnostic probes
  - **GPU Compute Benchmark Suite** *(default on)* — cuBLAS tensor throughput verification tools
- **Clean Provisioning & Uninstall**: Sets up writable runtime folders under `Program Files` and cleanly removes files, shortcuts, caches, and `PATH` entries on uninstall.
- **Unattended Install Support**: Supports standard Inno Setup silent flags (`/VERYSILENT /NORESTART`).

### All-in-One Management & Deployment Utility (GUI + CLI)
- **7-Tab WPF Interface** (`tools/gpu_unlock_utility/GpuUnlockUtility.ps1`) with matching CLI actions:
  1. **System & GPU Audit** — WMI/CIM & PCIe `VEN/DEV/SUBSYS` detection for Ampere GPUs
  2. **Pre-Flight Safety** — Secure Boot, BitLocker, and Fast Startup checks
  3. **USB Unlock Deployer** *(Recommended)* — FAT32 auto-detection and headless USB staging
  4. **Internal ESP Setup** *(Advanced / Optional)* — BCD boot configuration
  5. **Offline Compatibility Checker & Analyser** — read-only probe capture validation and report comparison
  6. **Verification & Telemetry** — live `nvidia-smi` telemetry and cuBLAS uplift verification
  7. **Emergency Recovery** — 1-click restoration of stock Windows Boot Manager (`{bootmgr}`)
- Includes companion scripts (`Check-Assets.ps1`, `download_assets.py`, `Launch-Utility.cmd`, `Launch-Utility.ps1`) and full documentation with UI screenshots in `tools/gpu_unlock_utility/README.md`.

### Hardware, Profile & Boot Improvements (since `v0.3.1`)
- **Offline Compatibility Reports**: Python-only, read-only checker for probe captures with English/Korean output and schema-validated report comparison (Format-2 JSON, excluding private paths/serials/firmware).
- **Broader Local Profile Support**: Per-machine nonzero PCI bus discovery (`GU_TARGET_BUS`), optional iGPU, and optional EDID driver support (`GU_NO_EDID_DRIVER`) for local headless profiles.
- **New & Expanded Profiles**:
  - Hardware-verified GA104 RTX 3070 Ti / TUF B660M-E D4 (aggregate console)
  - MSI B550M / RTX 3090 headless USB evidence (no iGPU, no EDID driver)
  - Contributor-reported B660M / Colorful RTX 3090 Ti internal profile
  - Bounded read-only capture and replay for RTX 3060 12GB (`248710de`, `250410de`) local candidates
- **Headless USB Cold Pre-Check**: Read-only cold pre-check before driver release.
- **PCIe & Evidence Hardening**: Preserves valid late PCIe v1/v2 capability layouts, enforces typed receipt bindings, and verifies exact evidence bytes against checked hashes.

### Benchmark Improvements
- Native benchmarks (`3070ti`, `3090`, `3090ti`) and `run-benchmark.ps1` now accept a single NVIDIA GPU on **any PCI bus** (no longer restricted to bus `01`) and report the actual CUDA PCI location.

---

## 📦 Downloads & Checksums

| File | Description | SHA-256 |
| :--- | :--- | :--- |
| `Windows-GPU-UNLOCK-Utility-Setup-0.3.2.exe` | Windows 10/11 (64-bit) Installer | `804db80e22fcfaab0c659cf595e431977dfec67ca14e8eb8fc3d6a5bfaa04172` |
| `Windows-GPU-UNLOCK-Utility-Setup-0.3.2.sha256` | SHA-256 checksum file for the installer | — |
| `windows-collector-only.zip` | Standalone read-only Windows inventory collector | `e57a97cf8185489da721d343b504677402ab2d38b489db1b7cc6831f932d22a6` |
| `windows-collector-only.sha256` | SHA-256 checksum file for the collector | — |

### Verify Download Integrity (PowerShell)
```powershell
(Get-FileHash .\Windows-GPU-UNLOCK-Utility-Setup-0.3.2.exe -Algorithm SHA256).Hash
```
Confirm the output matches:
```text
804db80e22fcfaab0c659cf595e431977dfec67ca14e8eb8fc3d6a5bfaa04172
```

---

## 🚀 Quick Start

1. Download and run `Windows-GPU-UNLOCK-Utility-Setup-0.3.2.exe` (or run silently via `.\Windows-GPU-UNLOCK-Utility-Setup-0.3.2.exe /VERYSILENT /NORESTART`).
2. Launch **Windows GPU UNLOCK Utility** from the Start Menu or run `gpu-unlock` in a terminal.
3. Follow the tabs from **System & GPU Audit** → **Pre-Flight Safety** → **USB Unlock Deployer**.

### Requirements
- Windows 10 / 11 (64-bit) or Windows Server 2022+ booted in **UEFI / GPT** mode
- PowerShell 5.1+ (built-in) and Python 3.8+ on `PATH` (for offline capture analysis)
- NVIDIA Ampere GPU (RTX 3060 / 3070 / 3070 Ti / 3080 / 3090 / 3090 Ti)
- Optional: LLVM/Clang (`winget install LLVM.LLVM`) if compiling a custom machine-specific unlock bootloader

---

## ⚠️ Important Notes
- **No proprietary firmware blobs are bundled.** Local `assets/*.bin` files and private profiles are excluded; use `Check-Assets.ps1` or see `docs/ASSETS.ko.md` / `tools/gpu_unlock_utility/README.md` for asset verification.
- Hardware probing and offline compatibility checks are **strictly read-only** and do not modify GPU ROM.
- Always keep the **USB route** as your primary deployment method and review the compatibility checks before proceeding.

**Full Changelog**: https://github.com/ahsanumair/Windows-GPU-UNLOCK/compare/v0.3.1...v0.3.2