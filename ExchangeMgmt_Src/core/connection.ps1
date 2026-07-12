# PowerShell TUI Exchange Management Console
# Author: Antigravity

param(
    [switch]$AutoAgree
)

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

# --- STARTUP MODULE CHECK & AUTO-INSTALL ---
$requiredModule = "ExchangeOnlineManagement"
if (-not (Get-Module -ListAvailable -Name $requiredModule)) {
    Write-Host "Required module '$requiredModule' is not installed." -ForegroundColor Yellow
    $choice = "N"
    if ($AutoAgree) {
        $choice = "Y"
    } else {
        try {
            $choice = Read-Host "Do you want to install it now in the CurrentUser scope? (Y/N)"
        } catch {
            $choice = "N"
        }
    }
    if ($choice -match '^[Yy]') {
        Write-Host "Installing module '$requiredModule'..." -ForegroundColor Cyan
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Install-Module -Name $requiredModule -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop
            Write-Host "Successfully installed '$requiredModule'." -ForegroundColor Green
            Start-Sleep -Seconds 2
        } catch {
            Write-Error "Failed to install module '$requiredModule': $_"
            if ($AutoAgree) {
                Write-Host "Cannot proceed. Exiting..."
                Exit 1
            } else {
                Write-Host "Press any key to exit..."
                [void][Console]::ReadKey($true)
                Exit 1
            }
        }
    } else {
        Write-Warning "Module '$requiredModule' is required for live Exchange integration. Proceeding in simulation mode."
        Start-Sleep -Seconds 2
    }
}

if (Get-Module -ListAvailable -Name $requiredModule) {
    try {
        Import-Module $requiredModule -ErrorAction Stop
    } catch {
        Write-Warning "Failed to import '$requiredModule': $_. Running in simulation mode."
        Start-Sleep -Seconds 2
    }
}

# --- LIVE EXCHANGE CONNECTION ---
if (Get-Module -ListAvailable -Name $requiredModule) {
    if (Get-Command Connect-ExchangeOnline -ErrorAction SilentlyContinue) {
        $isConnected = $false
        if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            $isConnected = $true
        } elseif (Get-Command Get-ConnectionInformation -ErrorAction SilentlyContinue) {
            $conn = Get-ConnectionInformation -ErrorAction SilentlyContinue
            if ($conn) { $isConnected = $true }
        }
        
        if (-not $isConnected) {
            $choice = "N"
            if ($AutoAgree) {
                $choice = "Y"
            } else {
                try {
                    $choice = Read-Host "Do you want to connect live to Exchange Online now? (Y/N)"
                } catch {
                    $choice = "N"
                }
            }
            if ($choice -match '^[Yy]') {
                Write-Host "Connecting to Exchange Online..." -ForegroundColor Cyan
                try {
                    Connect-ExchangeOnline -ErrorAction Stop
                    Write-Host "Connected successfully to Exchange Online." -ForegroundColor Green
                    Start-Sleep -Seconds 2
                } catch {
                    Write-Error "Failed to connect to Exchange Online: $_"
                    if (-not $AutoAgree) {
                        Write-Host "Press any key to proceed in simulation/dummy mode..."
                        [void][Console]::ReadKey($true)
                    } else {
                        Start-Sleep -Seconds 2
                    }
                }
            } else {
                Write-Host "Proceeding in simulation/dummy mode..." -ForegroundColor Gray
                Start-Sleep -Seconds 1
            }
        } else {
            Write-Host "Already connected to Exchange Online." -ForegroundColor Green
            Start-Sleep -Seconds 1
        }
    }
}

