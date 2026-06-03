# PowerShell Console TUI Toolkit

A premium suite of modern console Text User Interface (TUI) utilities replicating classic Windows administration tools. Built entirely in PowerShell with raw ANSI escape sequences, these utilities provide rich visual aesthetics, custom color palettes, smooth scrollable lists, dialog confirmations, and responsive layouts.

All tools share a unified console rendering and layout framework defined in `TuiLibrary.psm1`.

---

## The 7 Admin Utilities

1. **Event Viewer (`EventViewer.ps1`)**
   - Browse and query local Windows Event Logs.
   - Dynamic tree grouping (Windows Logs vs Application and Services Logs) and alphabetical sorting.
   - Advanced Filter Window (`Ctrl+F` or `Ctrl+1`) supporting multiple Level toggles, Event Source text-filtering, Event ID filtering, and search text.

2. **Resource Monitor (`RecMon.ps1`)**
   - Real-time CPU, Memory, Disk, and Network system telemetry.
   - Tab-based navigation and process resource usage tables.
   - High-performance, rolling block-character charts graphing live usage statistics.

3. **Device Manager (`DeviceManager.ps1`)**
   - View system hardware components grouped by type or connected bus hierarchy.
   - Hardware operations: Scan for changes, Update driver, Enable/Disable, and Uninstall devices.
   - Visual styling: Hidden devices shown in gray; disabled devices shown with prefix `[x]` and suffix `[Disabled]` in red.

4. **Devices and Printers (`DevicesPrinters.ps1`)**
   - Manage user-specific and system printers, printer ports, and hardware devices.
   - Read Registry profiles across active user hives (`HKEY_USERS`) via SID parsing.
   - Quick actions to set defaults, add printer ports, and delete devices.

5. **Programs and Features (`ProgramsFeatures.ps1`)**
   - Audit installed software with publishers, versions, installation dates, and sizes.
   - Interactive search-filtering (`S` key) displaying the active filter query dynamically.
   - Safe confirmations (requiring typing `confirm`) before executing Uninstall or Modify commands.

6. **Services Manager (`Services.ps1`)**
   - Explorer-style layout showing service trees (by Status or Startup Type) and detailed grids.
   - Operations: Start, Stop, Pause, Restart, and change Startup type (Auto, Manual, Disabled).
   - Info dialog (`i` key) displaying a search-free, read-only table of service properties.
   - Safety checks requiring explicit user text confirmations on state transitions.

7. **System Information (`MSInfo32.ps1`)**
   - Category tree for System Summary, Hardware Resources (IRQs, DMA, I/O, Memory), Components, and Software Environments.
   - Dynamic queries pulling from WMI/CIM endpoints to fill lists on-demand.
   - Bottom status line showing exact list values without border overrides.

---

## Build Pipeline

The project contains a DevOps compilation script that bundles `TuiLibrary.psm1` and driver scripts into standalone, publish-ready files.

### Requirements
- Windows OS
- PowerShell 5.1 or PowerShell Core 7.x

### Build Instructions
Run the main build script to execute validation tests and bundle the tools:
```powershell
# Build all 7 utilities
.\build.ps1

# Build a single specific utility
.\build.ps1 -Tool Services
```
This generates single-file scripts ending with `TUI.ps1` (e.g. `ServicesTUI.ps1`) which are self-contained and ready to execute. Built files are ignored by git.

---

## Footnote: Release & Publication (Owner Only)

The `publish.ps1` script is used to release updates to the PowerShell Gallery. It performs patch version increments, validates tests, builds, and pushes the selected scripts.

### How to Release
1. Set your NuGet API key in your terminal session environment:
   ```powershell
   $env:PSGALLERY_API_KEY = "your-api-key"
   ```
2. Run the publication script:
   ```powershell
   # Publish all tools to PSGallery
   .\publish.ps1

   # Publish a single tool
   .\publish.ps1 -Tool Services
   ```
This automatically updates the local `*TUI.version.txt` and runs `Publish-Script` to make the tool installable via `Install-Script -Name <Tool>TUI`.

---

## Git SSH Setup on Windows

This repository uses SSH authentication. Below are two clean ways to configure SSH credentials without exposing private keys.

### Method A: Global SSH Configuration (Recommended)
Define a host entry in your Windows SSH config file (`C:\Users\<Username>\.ssh\config`):
```text
Host github.com
    HostName github.com
    User git
    IdentityFile C:/Users/<Username>/.ssh/id_psgallery
    IdentitiesOnly yes
```
Once configured, standard git commands (`git push`, `git pull`) authenticate automatically using your private key.

### Method B: Environment Variable (.env file)
If you prefer a project-specific environment setup, use `GIT_SSH_COMMAND`:
1. Create a `.env` file in the project root:
   ```ini
   GIT_SSH_COMMAND="ssh -i C:/Users/<Username>/.ssh/id_psgallery -o IdentitiesOnly=yes"
   ```
2. In your PowerShell terminal, load the variable before running git:
   ```powershell
   if (Test-Path .env) {
       Get-Content .env | ForEach-Object {
           if ($_ -match '^([^#=]+)=(.*)$') {
               $varName = $Matches[1].Trim()
               $varVal = $Matches[2].Trim("'`\" ")
               [System.Environment]::SetEnvironmentVariable($varName, $varVal, "Process")
           }
       }
   }
   ```
