# PowerShell TUI Resource Monitor Main Driver
# Run this script to start the Resource Monitor console interface.
# Author: Antigravity

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

# --- PERFORMANCE DATA COLLECTOR ENGINE ---
$global:perfRunspace = $null
$global:perfPowerShell = $null
$global:perfAsyncResult = $null

function Start-PerformanceDataCollector {
    $global:sharedData = [hashtable]::Synchronized(@{
        NewDataAvailable = $false
        Running = $true
        
        CPUUsage = 0.0
        MemoryAvailableBytes = 0.0
        MemoryCommittedBytes = 0.0
        MemoryCommitLimit = 0.0
        MemoryPagesPerSec = 0.0
        MemoryPageFaultsPerSec = 0.0
        MemoryTotalPhysical = 0.0
        MemoryUsedPhysical = 0.0
        
        DiskReadBytesPerSec = 0.0
        DiskWriteBytesPerSec = 0.0
        DiskPercentTime = 0.0
        
        NetworkBytesTotalPerSec = 0.0
        
        OverviewProcesses = [System.Collections.ArrayList]::new()
        CPUProcesses = [System.Collections.ArrayList]::new()
        MemoryProcesses = [System.Collections.ArrayList]::new()
        DiskProcesses = [System.Collections.ArrayList]::new()
        NetworkProcesses = [System.Collections.ArrayList]::new()
        NetworkInterfaces = [System.Collections.ArrayList]::new()
        
        ErrorMsg = ""
    })
    
    $collectorScript = {
        param($shared)
        
        try {
            Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction SilentlyContinue
            $compInfo = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
            $shared.MemoryTotalPhysical = $compInfo.TotalPhysicalMemory
        } catch {
            $shared.MemoryTotalPhysical = 8GB # fallback
        }
        
        $numProcs = [Environment]::ProcessorCount
        if ($numProcs -le 0) { $numProcs = 1 }
        
        $warmupCounters = @(
            '\Processor(_Total)\% Processor Time',
            '\Process(*)\% Processor Time'
        )
        Get-Counter -Counter $warmupCounters -ErrorAction SilentlyContinue | Out-Null
        
        while ($shared.Running) {
            $startLoop = Get-Date
            
            try {
                $counters = @(
                    '\Processor(_Total)\% Processor Time',
                    '\Memory\Available Bytes',
                    '\Memory\Committed Bytes',
                    '\Memory\Commit Limit',
                    '\Memory\Pages/sec',
                    '\Memory\Page Faults/sec',
                    '\PhysicalDisk(_Total)\Disk Read Bytes/sec',
                    '\PhysicalDisk(_Total)\Disk Write Bytes/sec',
                    '\PhysicalDisk(_Total)\% Disk Time',
                    '\Network Interface(*)\Bytes Total/sec',
                    
                    '\Process(*)\ID Process',
                    '\Process(*)\% Processor Time',
                    '\Process(*)\Working Set',
                    '\Process(*)\Working Set - Private',
                    '\Process(*)\Private Bytes',
                    '\Process(*)\Thread Count',
                    '\Process(*)\Handle Count',
                    '\Process(*)\IO Read Bytes/sec',
                    '\Process(*)\IO Write Bytes/sec',
                    '\Process(*)\IO Other Bytes/sec',
                    '\Process(*)\Page Faults/sec'
                )
                
                $data = Get-Counter -Counter $counters -ErrorAction SilentlyContinue
                
                if ($null -ne $data) {
                    $procHashes = @{}
                    $netInterfaces = @{}
                    $netTotal = 0.0
                    
                    foreach ($sample in $data.CounterSamples) {
                        $path = $sample.Path
                        $cooked = $sample.CookedValue
                        
                        if ($path -like '*\processor(_total)\% processor time*') {
                            $shared.CPUUsage = $cooked
                        }
                        elseif ($path -like '*\memory\available bytes*') {
                            $shared.MemoryAvailableBytes = $cooked
                            $shared.MemoryUsedPhysical = $shared.MemoryTotalPhysical - $cooked
                        }
                        elseif ($path -like '*\memory\committed bytes*') {
                            $shared.MemoryCommittedBytes = $cooked
                        }
                        elseif ($path -like '*\memory\commit limit*') {
                            $shared.MemoryCommitLimit = $cooked
                        }
                        elseif ($path -like '*\memory\pages/sec*') {
                            $shared.MemoryPagesPerSec = $cooked
                        }
                        elseif ($path -like '*\memory\page faults/sec*') {
                            $shared.MemoryPageFaultsPerSec = $cooked
                        }
                        elseif ($path -like '*\physicaldisk(_total)\disk read bytes/sec*') {
                            $shared.DiskReadBytesPerSec = $cooked
                        }
                        elseif ($path -like '*\physicaldisk(_total)\disk write bytes/sec*') {
                            $shared.DiskWriteBytesPerSec = $cooked
                        }
                        elseif ($path -like '*\physicaldisk(_total)\% disk time*') {
                            $shared.DiskPercentTime = $cooked
                        }
                        elseif ($path -match '\\network interface\(([^)]+)\)\\bytes total/sec') {
                            $interfaceName = $Matches[1]
                            if ($interfaceName -ne '_total') {
                                $netInterfaces[$interfaceName] = $cooked
                            }
                            $netTotal += $cooked
                        }
                        elseif ($path -match '\\process\(([^)]+)\)\\(.+)$') {
                            $instance = $Matches[1]
                            $counterName = $Matches[2].ToLower().Trim()
                            
                            if ($instance -eq '_total' -or $instance -eq 'idle') {
                                continue
                            }
                            
                            if (-not $procHashes.ContainsKey($instance)) {
                                $procHashes[$instance] = @{
                                    Instance = $instance
                                    Name = $instance -replace '#\d+$', ''
                                    PID = $null
                                    CPU = 0.0
                                    WS = 0.0
                                    Private = 0.0
                                    Commit = 0.0
                                    Threads = 0
                                    Handles = 0
                                    IORead = 0.0
                                    IOWrite = 0.0
                                    Network = 0.0
                                    PageFaults = 0.0
                                }
                            }
                            
                            switch ($counterName) {
                                'id process' { $procHashes[$instance]['PID'] = [int]$cooked }
                                '% processor time' { $procHashes[$instance]['CPU'] = [double]$cooked / $numProcs }
                                'working set' { $procHashes[$instance]['WS'] = [double]$cooked }
                                'working set - private' { $procHashes[$instance]['Private'] = [double]$cooked }
                                'private bytes' { $procHashes[$instance]['Commit'] = [double]$cooked }
                                'thread count' { $procHashes[$instance]['Threads'] = [int]$cooked }
                                'handle count' { $procHashes[$instance]['Handles'] = [int]$cooked }
                                'io read bytes/sec' { $procHashes[$instance]['IORead'] = [double]$cooked }
                                'io write bytes/sec' { $procHashes[$instance]['IOWrite'] = [double]$cooked }
                                'io other bytes/sec' { $procHashes[$instance]['Network'] = [double]$cooked }
                                'page faults/sec' { $procHashes[$instance]['PageFaults'] = [double]$cooked }
                            }
                        }
                    }
                    
                    $shared.NetworkBytesTotalPerSec = $netTotal
                    
                    $allProcs = [System.Collections.ArrayList]::new()
                    foreach ($h in $procHashes.Values) {
                        if ($null -ne $h['PID'] -and $h['PID'] -gt 0) {
                            # Calculate total disk for overview
                            $h['DiskTotal'] = $h['IORead'] + $h['IOWrite']
                            $allProcs.Add([PSCustomObject]$h) | Out-Null
                        }
                    }
                    
                    $shared.OverviewProcesses = [System.Collections.ArrayList]::new(($allProcs | Sort-Object CPU -Descending))
                    $shared.CPUProcesses = $shared.OverviewProcesses
                    $shared.MemoryProcesses = [System.Collections.ArrayList]::new(($allProcs | Sort-Object WS -Descending))
                    $shared.DiskProcesses = [System.Collections.ArrayList]::new(($allProcs | Sort-Object DiskTotal -Descending))
                    $shared.NetworkProcesses = [System.Collections.ArrayList]::new(($allProcs | Sort-Object Network -Descending))
                    
                    $netInterfaceList = [System.Collections.ArrayList]::new()
                    foreach ($k in $netInterfaces.Keys) {
                        $netInterfaceList.Add([PSCustomObject]@{
                            Interface = $k
                            BytesTotalPerSec = $netInterfaces[$k]
                        }) | Out-Null
                    }
                    $shared.NetworkInterfaces = $netInterfaceList
                    
                    $shared.NewDataAvailable = $true
                    $shared.ErrorMsg = ""
                }
            } catch {
                $shared.ErrorMsg = $_.ToString()
            }
            
            $elapsed = (Get-Date) - $startLoop
            $sleepMs = 1000 - $elapsed.TotalMilliseconds
            if ($sleepMs -lt 100) { $sleepMs = 100 }
            
            $sleepSteps = [int]($sleepMs / 50)
            for ($s = 0; $s -lt $sleepSteps; $s++) {
                if (-not $shared.Running) { break }
                Start-Sleep -Milliseconds 50
            }
        }
    }
    
    $global:perfRunspace = [runspacefactory]::CreateRunspace()
    $global:perfRunspace.Open()
    
    $global:perfPowerShell = [PowerShell]::Create()
    $global:perfPowerShell.Runspace = $global:perfRunspace
    
    [void]$global:perfPowerShell.AddScript($collectorScript).AddArgument($global:sharedData)
    $global:perfAsyncResult = $global:perfPowerShell.BeginInvoke()
}

function Stop-PerformanceDataCollector {
    if ($null -ne $global:sharedData) {
        $global:sharedData.Running = $false
    }
    if ($null -ne $global:perfPowerShell) {
        try {
            $global:perfPowerShell.EndInvoke($global:perfAsyncResult)
        } catch {}
        $global:perfPowerShell.Dispose()
        $global:perfPowerShell = $null
    }
    if ($null -ne $global:perfRunspace) {
        $global:perfRunspace.Close()
        $global:perfRunspace.Dispose()
        $global:perfRunspace = $null
    }
}

function Get-ActiveResMonData {
    if ($null -eq $global:sharedData) { return $false }
    if ($global:sharedData.NewDataAvailable) {
        $global:sharedData.NewDataAvailable = $false
        
        $global:cpuUsage = $global:sharedData.CPUUsage
        $global:memAvailable = $global:sharedData.MemoryAvailableBytes
        $global:memCommitted = $global:sharedData.MemoryCommittedBytes
        $global:memCommitLimit = $global:sharedData.MemoryCommitLimit
        $global:memPagesPerSec = $global:sharedData.MemoryPagesPerSec
        $global:memPageFaults = $global:sharedData.MemoryPageFaultsPerSec
        $global:memTotal = $global:sharedData.MemoryTotalPhysical
        $global:memUsed = $global:sharedData.MemoryUsedPhysical
        
        $global:diskRead = $global:sharedData.DiskReadBytesPerSec
        $global:diskWrite = $global:sharedData.DiskWriteBytesPerSec
        $global:diskActive = $global:sharedData.DiskPercentTime
        
        $global:networkTotal = $global:sharedData.NetworkBytesTotalPerSec
        $global:networkInterfaces = $global:sharedData.NetworkInterfaces.Clone()
        
        $global:overviewProcs = $global:sharedData.OverviewProcesses.Clone()
        $global:cpuProcs = $global:sharedData.CPUProcesses.Clone()
        $global:memProcs = $global:sharedData.MemoryProcesses.Clone()
        $global:diskProcs = $global:sharedData.DiskProcesses.Clone()
        $global:networkProcs = $global:sharedData.NetworkProcesses.Clone()
        
        return $true
    }
    return $false
}

# --- ROLLING GRAPH RENDERER ---
function Draw-RollingGraph($startX, $startY, $width, $height, $history, $maxVal, $colorName, $unit) {
    if ($maxVal -le 0) { $maxVal = 1 }
    
    $axisWidth = 0
    if ($width -ge 18) { $axisWidth = 11 }
    $drawWidth = $width - $axisWidth
    
    $historyCount = if ($null -eq $history) { 0 } else { $history.Count }
    $data = [double[]]::new($drawWidth)
    for ($i = 0; $i -lt $drawWidth; $i++) {
        $histIndex = $historyCount - $drawWidth + $i
        if ($histIndex -ge 0 -and $histIndex -lt $historyCount) {
            $data[$i] = [double]$history[$histIndex]
        } else {
            $data[$i] = 0.0
        }
    }
    
    $reset = Get-ANSIColor 'Reset'
    $color = Get-ANSIColor $colorName
    $axisColor = Get-ANSIColor 'Gray'
    
    for ($row = $height - 1; $row -ge 0; $row--) {
        $axisPart = ""
        if ($axisWidth -gt 0) {
            $label = ""
            $tick = "│"
            if ($row -eq $height - 1) {
                if ($unit -eq '%') { $label = "100 %" }
                else {
                    if ($maxVal -ge 1GB) { $maxStr = "{0:N1} GB" -f ($maxVal / 1GB) }
                    elseif ($maxVal -ge 1MB) { $maxStr = "{0:N1} MB" -f ($maxVal / 1MB) }
                    elseif ($maxVal -ge 1KB) { $maxStr = "{0:N1} KB" -f ($maxVal / 1KB) }
                    else { $maxStr = "{0:N0} B" -f $maxVal }
                    $label = "$maxStr/s"
                }
                $tick = "┤"
            }
            elseif ($row -eq 0) {
                if ($unit -eq '%') { $label = "0 %" } else { $label = "0 B/s" }
                $tick = "┴"
            }
            elseif ($row -eq [int]($height / 2)) {
                if ($unit -eq '%') { $label = "50 %" }
                else {
                    $midVal = $maxVal / 2
                    if ($midVal -ge 1GB) { $midStr = "{0:N1} GB" -f ($midVal / 1GB) }
                    elseif ($midVal -ge 1MB) { $midStr = "{0:N1} MB" -f ($midVal / 1MB) }
                    elseif ($midVal -ge 1KB) { $midStr = "{0:N1} KB" -f ($midVal / 1KB) }
                    else { $midStr = "{0:N0} B" -f $midVal }
                    $label = "$midStr/s"
                }
                $tick = "┤"
            }
            
            $paddedLabel = $label.PadLeft(10)
            $axisPart = "$axisColor$paddedLabel$tick$reset"
        }
        
        $lineChars = [char[]]::new($drawWidth)
        for ($col = 0; $col -lt $drawWidth; $col++) {
            $val = $data[$col]
            $h = ($val / $maxVal) * $height
            if ($h -gt $row) {
                $lineChars[$col] = '+'
            } else {
                $lineChars[$col] = ' '
            }
        }
        
        $y = $startY + ($height - 1 - $row)
        Set-Cursor $startX $y
        $rowStr = [string]::new($lineChars)
        [Console]::Write("$axisPart$color$rowStr$reset")
    }
}

# --- DETAILS / HEALTH ALERTS PANEL ---
function Draw-ResMonSummary($tabIndex, $width, $height) {
    $startX = $global:leftWidth + 2
    $startY = $global:mainHeight + 2
    $summaryHeight = $height - $global:mainHeight - 4
    if ($summaryHeight -lt 1) { return }
    
    $reset = Get-ANSIColor 'Reset'
    $lines = [System.Collections.ArrayList]::new()
    $alertColor = 'Reset'
    $alertStartIdx = $null
    
    switch ($tabIndex) {
        0 {
            $lines.Add("  SYSTEM OVERVIEW METRICS") | Out-Null
            $lines.Add("  ───────────────────────") | Out-Null
            $lines.Add("  Global CPU Usage:       $("{0:F1} %" -f $global:cpuUsage)") | Out-Null
            $memPct = if ($global:memTotal -gt 0) { ($global:memUsed / $global:memTotal) * 100 } else { 0 }
            $lines.Add("  Physical RAM Used:      $(Format-Bytes $global:memUsed) / $(Format-Bytes $global:memTotal) ($("{0:F1} %" -f $memPct))") | Out-Null
            $lines.Add("  Commit Charge:          $(Format-Bytes $global:memCommitted) / $(Format-Bytes $global:memCommitLimit)") | Out-Null
            $lines.Add("  Disk Read/Write:        Read: $(Format-Bytes $global:diskRead)/s | Write: $(Format-Bytes $global:diskWrite)/s") | Out-Null
            $lines.Add("  Disk Active Time:       $("{0:F1} %" -f $global:diskActive)") | Out-Null
            $lines.Add("  Network Bandwidth:      Total: $(Format-Bytes $global:networkTotal)/s") | Out-Null
        }
        1 {
            $lines.Add("  CPU METRICS & SUMMARY") | Out-Null
            $lines.Add("  ─────────────────────") | Out-Null
            $lines.Add("  Logical Processor Count:  $([Environment]::ProcessorCount)") | Out-Null
            $lines.Add("  Overall CPU Usage:        $("{0:F1} %" -f $global:cpuUsage)") | Out-Null
            if ($global:cpuProcs -and $global:cpuProcs.Count -gt 0) {
                $top = $global:cpuProcs[0]
                $lines.Add("  Top Process CPU Hog:      $($top.Name) (PID: $($top.PID)) - $("{0:F1} %" -f $top.CPU)") | Out-Null
            } else {
                $lines.Add("  Top Process CPU Hog:      None") | Out-Null
            }
        }
        2 {
            $lines.Add("  PHYSICAL RAM & SWAP PAGE FILE") | Out-Null
            $lines.Add("  ─────────────────────────────") | Out-Null
            $lines.Add("  Available Physical Memory:  $(Format-Bytes $global:memAvailable)") | Out-Null
            $lines.Add("  Used Physical Memory:       $(Format-Bytes $global:memUsed) / $(Format-Bytes $global:memTotal)") | Out-Null
            
            $commitPct = if ($global:memCommitLimit -gt 0) { ($global:memCommitted / $global:memCommitLimit) * 100 } else { 0 }
            $lines.Add("  Commit Charge Status:       $(Format-Bytes $global:memCommitted) / $(Format-Bytes $global:memCommitLimit) ($("{0:F1} %" -f $commitPct))") | Out-Null
            $lines.Add("  Memory Paging Rates:        Pages/sec: $("{0:F1}" -f $global:memPagesPerSec) | Page Faults/sec: $("{0:F1}" -f $global:memPageFaults)") | Out-Null
            $lines.Add("") | Out-Null
            
            $isExhausted = ($global:memAvailable -lt 512MB) -or ($commitPct -gt 95)
            $isThrashing = ($commitPct -gt 80) -and (($global:memPagesPerSec -gt 150) -or ($global:memPageFaults -gt 8000))
            
            if ($isExhausted) {
                $lines.Add("  ┌─────────────────────────────────────────────────────────────┐") | Out-Null
                $lines.Add("  │  CRITICAL ALERT: PHYSICAL MEMORY EXHAUSTED                  │") | Out-Null
                $lines.Add("  │  Available RAM is critically low. Close active programs.   │") | Out-Null
                $lines.Add("  └─────────────────────────────────────────────────────────────┘") | Out-Null
                $alertColor = 'Error'
                $alertStartIdx = $lines.Count - 4
            } elseif ($isThrashing) {
                $lines.Add("  ┌─────────────────────────────────────────────────────────────┐") | Out-Null
                $lines.Add("  │  WARNING ALERT: RAM THRASHING DETECTED                      │") | Out-Null
                $lines.Add("  │  High paging rates. Hard disk swapping is slowing down.      │") | Out-Null
                $lines.Add("  └─────────────────────────────────────────────────────────────┘") | Out-Null
                $alertColor = 'Warning'
                $alertStartIdx = $lines.Count - 4
            } else {
                $lines.Add("  ┌─────────────────────────────────────────────────────────────┐") | Out-Null
                $lines.Add("  │  STATUS: SYSTEM MEMORY HEALTHY                              │") | Out-Null
                $lines.Add("  │  RAM utilization and paging activity are within normal range.│") | Out-Null
                $lines.Add("  └─────────────────────────────────────────────────────────────┘") | Out-Null
                $alertColor = 'Info'
                $alertStartIdx = $lines.Count - 4
            }
        }
        3 {
            $lines.Add("  DISK ACTIVITY METRICS") | Out-Null
            $lines.Add("  ─────────────────────") | Out-Null
            $lines.Add("  Total Disk Read Rate:     $(Format-Bytes $global:diskRead)/s") | Out-Null
            $lines.Add("  Total Disk Write Rate:    $(Format-Bytes $global:diskWrite)/s") | Out-Null
            $lines.Add("  Physical Disk Active %:   $("{0:F1} %" -f $global:diskActive)") | Out-Null
        }
        4 {
            $lines.Add("  NETWORK BANDWIDTH SUMMARY") | Out-Null
            $lines.Add("  ─────────────────────────") | Out-Null
            $lines.Add("  Total Interface Activity: $(Format-Bytes $global:networkTotal)/s") | Out-Null
            $lines.Add("") | Out-Null
            $lines.Add("  Network Interfaces:") | Out-Null
            
            $activeIfaces = $global:networkInterfaces | Where-Object { $_.BytesTotalPerSec -gt 0 } | Sort-Object BytesTotalPerSec -Descending
            if ($activeIfaces) {
                foreach ($iface in $activeIfaces) {
                    $lines.Add("    - $($iface.Interface): $(Format-Bytes $iface.BytesTotalPerSec)/s") | Out-Null
                }
            } else {
                $allIfaces = $global:networkInterfaces | Sort-Object Interface
                if ($allIfaces) {
                    foreach ($iface in ($allIfaces | Select-Object -First 3)) {
                        $lines.Add("    - $($iface.Interface): 0 B/s") | Out-Null
                    }
                } else {
                    $lines.Add("    - No network interfaces detected.") | Out-Null
                }
            }
        }
    }
    
    for ($i = 0; $i -lt $summaryHeight; $i++) {
        $y = $startY + $i
        $lineText = ""
        $color = 'Reset'
        
        if ($i -lt $lines.Count) {
            $lineText = $lines[$i]
            if ($tabIndex -eq 2 -and $null -ne $alertStartIdx -and $i -ge $alertStartIdx) {
                $color = $alertColor
            }
        }
        
        $padded = $lineText.PadRight($width).Substring(0, $width)
        Write-At $startX $y $padded $color
    }
}

# --- STATE VARIABLES ---
$global:resMonSelectedIndex = 0
$resMonSelectedIndex = 0
$resMonScrollOffset = 0

$global:cpuUsage = 0.0
$global:memAvailable = 0.0
$global:memCommitted = 0.0
$global:memCommitLimit = 0.0
$global:memPagesPerSec = 0.0
$global:memPageFaults = 0.0
$global:memTotal = 0.0
$global:memUsed = 0.0
$global:diskRead = 0.0
$global:diskWrite = 0.0
$global:diskActive = 0.0
$global:networkTotal = 0.0

$global:overviewProcs = [System.Collections.ArrayList]::new()
$global:cpuProcs = [System.Collections.ArrayList]::new()
$global:memProcs = [System.Collections.ArrayList]::new()
$global:diskProcs = [System.Collections.ArrayList]::new()
$global:networkProcs = [System.Collections.ArrayList]::new()
$global:networkInterfaces = [System.Collections.ArrayList]::new()

$global:cpuHistory = [System.Collections.ArrayList]::new()
$global:memHistory = [System.Collections.ArrayList]::new()
$global:diskHistory = [System.Collections.ArrayList]::new()
$global:networkHistory = [System.Collections.ArrayList]::new()

$resMonTabs = [System.Collections.ArrayList]::new(@(
    [PSCustomObject]@{ Label = "Overview"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Label = "CPU"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Label = "Memory"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Label = "Disk"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Label = "Network"; Level = 0; IsLeaf = $true }
))

# Columns config
$overviewCols = @(
    @{ Label = "Image Name"; Prop = "Name"; Align = "Left"; Width = 15 }
    @{ Label = "PID"; Prop = "PID"; Align = "Right"; Width = 8 }
    @{ Label = "CPU %"; Prop = "CPU"; Align = "Right"; Width = 8; Format = "Percent" }
    @{ Label = "Working Set"; Prop = "WS"; Align = "Right"; Width = 12; Format = "MB" }
    @{ Label = "Disk Total"; Prop = "DiskTotal"; Align = "Right"; Width = 12; Format = "Bytes" }
)
$cpuCols = @(
    @{ Label = "Image Name"; Prop = "Name"; Align = "Left"; Width = 15 }
    @{ Label = "PID"; Prop = "PID"; Align = "Right"; Width = 8 }
    @{ Label = "CPU %"; Prop = "CPU"; Align = "Right"; Width = 8; Format = "Percent" }
    @{ Label = "Threads"; Prop = "Threads"; Align = "Right"; Width = 8 }
    @{ Label = "Handles"; Prop = "Handles"; Align = "Right"; Width = 8 }
)
$memCols = @(
    @{ Label = "Image Name"; Prop = "Name"; Align = "Left"; Width = 15 }
    @{ Label = "PID"; Prop = "PID"; Align = "Right"; Width = 8 }
    @{ Label = "Commit"; Prop = "Commit"; Align = "Right"; Width = 12; Format = "MB" }
    @{ Label = "Working Set"; Prop = "WS"; Align = "Right"; Width = 12; Format = "MB" }
    @{ Label = "Private"; Prop = "Private"; Align = "Right"; Width = 12; Format = "MB" }
    @{ Label = "Page Faults"; Prop = "PageFaults"; Align = "Right"; Width = 12; Format = "Decimal" }
)
$diskCols = @(
    @{ Label = "Image Name"; Prop = "Name"; Align = "Left"; Width = 15 }
    @{ Label = "PID"; Prop = "PID"; Align = "Right"; Width = 8 }
    @{ Label = "Read Bytes"; Prop = "IORead"; Align = "Right"; Width = 12; Format = "Bytes" }
    @{ Label = "Write Bytes"; Prop = "IOWrite"; Align = "Right"; Width = 12; Format = "Bytes" }
    @{ Label = "Total Bytes"; Prop = "DiskTotal"; Align = "Right"; Width = 12; Format = "Bytes" }
)
$networkCols = @(
    @{ Label = "Image Name"; Prop = "Name"; Align = "Left"; Width = 15 }
    @{ Label = "PID"; Prop = "PID"; Align = "Right"; Width = 8 }
    @{ Label = "I/O Other"; Prop = "Network"; Align = "Right"; Width = 15; Format = "Bytes" }
)

# Start background performance runspace collector
Start-PerformanceDataCollector

$width = [Console]::WindowWidth
$height = [Console]::WindowHeight
Update-LayoutDimensions $width $height
$rightWidth = $width - $global:leftWidth - 4

$global:focusArea = 0

Initialize-Console
[Console]::Write("$ESC[2J")

$redrawAll = $true
$needsTreeRedraw = $true
$needsTableRedraw = $true
$needsDetailsRedraw = $true
$needsStatusRedraw = $true
$statusText = "Gathering telemetry... Use Up/Down to navigate tabs."

try {
    while ($true) {
        # 1. Resize Check
        $newWidth = [Console]::WindowWidth
        $newHeight = [Console]::WindowHeight
        if ($newWidth -ne $width -or $newHeight -ne $height) {
            $width = $newWidth
            $height = $newHeight
            Update-LayoutDimensions $width $height
            $rightWidth = $width - $global:leftWidth - 4
            
            [Console]::Write("$ESC[2J")
            $redrawAll = $true
        }
        
        # 2. Telemetry Refresh (once per second)
        if (Get-ActiveResMonData) {
            $tableWidth = [int]($rightWidth * 0.6)
            $graphWidth = $rightWidth - $tableWidth - 1
            $maxHistory = $graphWidth
            if ($maxHistory -lt 10) { $maxHistory = 10 }
            
            # CPU
            $global:cpuHistory.Add($global:cpuUsage) | Out-Null
            while ($global:cpuHistory.Count -gt $maxHistory) { $global:cpuHistory.RemoveAt(0) }
            
            # Memory
            $memPercent = if ($global:memTotal -gt 0) { ($global:memUsed / $global:memTotal) * 100 } else { 0 }
            $global:memHistory.Add($memPercent) | Out-Null
            while ($global:memHistory.Count -gt $maxHistory) { $global:memHistory.RemoveAt(0) }
            
            # Disk
            $global:diskHistory.Add($global:diskActive) | Out-Null
            while ($global:diskHistory.Count -gt $maxHistory) { $global:diskHistory.RemoveAt(0) }
            
            # Network
            $global:networkHistory.Add($global:networkTotal) | Out-Null
            while ($global:networkHistory.Count -gt $maxHistory) { $global:networkHistory.RemoveAt(0) }
            
            $needsTableRedraw = $true
            $needsDetailsRedraw = $true
        }
        
        # 3. Redraw Screen
        if ($redrawAll) {
            Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "CATEGORIES" "PROCESS LIST" "SYSTEM SUMMARY" -RightTopWidthPercent 0.6
            Draw-Menu $width @("Ctrl+1: Overview", "Ctrl+2: CPU", "Ctrl+3: Memory", "Ctrl+4: Disk", "Ctrl+5: Network", "Ctrl+Q: Exit")
            $needsTreeRedraw = $true
            $needsTableRedraw = $true
            $needsDetailsRedraw = $true
            $needsStatusRedraw = $true
            $redrawAll = $false
        }
        
        if ($needsTreeRedraw) {
            # Use Tree component mapping
            Draw-TreeView $resMonTabs $global:resMonSelectedIndex 0 $global:leftWidth ($height - 4) ($global:focusArea -eq 0)
            $needsTreeRedraw = $false
        }
        
        if ($needsTableRedraw) {
            $tableWidth = [int]($rightWidth * 0.6)
            $cols = switch ($global:resMonSelectedIndex) {
                0 { $overviewCols }
                1 { $cpuCols }
                2 { $memCols }
                3 { $diskCols }
                4 { $networkCols }
            }
            $activeProcs = switch ($global:resMonSelectedIndex) {
                0 { $global:overviewProcs }
                1 { $global:cpuProcs }
                2 { $global:memProcs }
                3 { $global:diskProcs }
                4 { $global:networkProcs }
            }
            
            # Dynamically size 'Name' column to fill table width
            $totalW = 0
            foreach ($col in $cols) {
                if ($col.Prop -ne 'Name') { $totalW += $col.Width + 1 }
            }
            $nameCol = $cols | Where-Object { $_.Prop -eq 'Name' }
            if ($nameCol) {
                $nameCol.Width = $tableWidth - $totalW - 1
                if ($nameCol.Width -lt 8) { $nameCol.Width = 8 }
            }
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $cols $tableWidth
            Draw-TableRows $activeProcs $resMonSelectedIndex $resMonScrollOffset $cols ($global:leftWidth + 2) 3 $tableWidth ($global:mainHeight - 2) ($global:focusArea -eq 1)
            
            # Draw Rolling Graph
            $graphWidth = $rightWidth - $tableWidth - 1
            $graphX = $global:leftWidth + 3 + $tableWidth
            $graphHistory = switch ($global:resMonSelectedIndex) {
                0 { $global:cpuHistory }
                1 { $global:cpuHistory }
                2 { $global:memHistory }
                3 { $global:diskHistory }
                4 { $global:networkHistory }
            }
            $maxVal = switch ($global:resMonSelectedIndex) {
                0 { 100.0 }
                1 { 100.0 }
                2 { 100.0 }
                3 { 100.0 }
                4 {
                    $maxN = 100KB
                    foreach ($v in $global:networkHistory) { if ($v -gt $maxN) { $maxN = $v } }
                    $maxN
                }
            }
            $colorName = switch ($global:resMonSelectedIndex) {
                0 { 'Cyan' }
                1 { 'Cyan' }
                2 { 'Warning' }
                3 { 'Info' }
                4 { 'Blue' }
            }
            $unit = if ($global:resMonSelectedIndex -eq 4) { '/s' } else { '%' }
            Draw-RollingGraph $graphX 2 $graphWidth ($global:mainHeight - 1) $graphHistory $maxVal $colorName $unit
            
            $needsTableRedraw = $false
        }
        
        if ($needsDetailsRedraw) {
            Draw-ResMonSummary $global:resMonSelectedIndex $rightWidth $height
            $needsDetailsRedraw = $false
        }
        
        if ($needsStatusRedraw) {
            $focusTxt = switch ($global:focusArea) {
                0 { "Categories" }
                1 { "Process List" }
                2 { "Summary" }
            }
            Draw-Status $statusText $focusTxt "Tab: Switch Pane" $width $height
            $needsStatusRedraw = $false
        }
        
        Set-Cursor 0 0
        
        # 4. Input handling
        if (-not [Console]::KeyAvailable) {
            Start-Sleep -Milliseconds 15
            continue
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl) {
            if ($key.Key -eq 'D1') {
                $global:resMonSelectedIndex = 0
                $resMonSelectedIndex = 0
                $resMonScrollOffset = 0
                $statusText = "Selected Overview category."
                $redrawAll = $true
                continue
            }
            if ($key.Key -eq 'D2') {
                $global:resMonSelectedIndex = 1
                $resMonSelectedIndex = 0
                $resMonScrollOffset = 0
                $statusText = "Selected CPU category."
                $redrawAll = $true
                continue
            }
            if ($key.Key -eq 'D3') {
                $global:resMonSelectedIndex = 2
                $resMonSelectedIndex = 0
                $resMonScrollOffset = 0
                $statusText = "Selected Memory category."
                $redrawAll = $true
                continue
            }
            if ($key.Key -eq 'D4') {
                $global:resMonSelectedIndex = 3
                $resMonSelectedIndex = 0
                $resMonScrollOffset = 0
                $statusText = "Selected Disk category."
                $redrawAll = $true
                continue
            }
            if ($key.Key -eq 'D5') {
                $global:resMonSelectedIndex = 4
                $resMonSelectedIndex = 0
                $resMonScrollOffset = 0
                $statusText = "Selected Network category."
                $redrawAll = $true
                continue
            }
            if ($key.Key -eq 'Q') {
                break
            }
        }
        
        # Focus Panel keys
        if ($global:focusArea -eq 0) {
            # Categories
            if ($key.Key -eq 'UpArrow') {
                if ($global:resMonSelectedIndex -gt 0) {
                    $global:resMonSelectedIndex--
                    $resMonSelectedIndex = 0
                    $resMonScrollOffset = 0
                    $needsTreeRedraw = $true
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($global:resMonSelectedIndex -lt 4) {
                    $global:resMonSelectedIndex++
                    $resMonSelectedIndex = 0
                    $resMonScrollOffset = 0
                    $needsTreeRedraw = $true
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                $global:focusArea = 1
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 1) {
            # Process List
            $tableHeight = $global:mainHeight - 1
            $activeProcs = switch ($global:resMonSelectedIndex) {
                0 { $global:overviewProcs }
                1 { $global:cpuProcs }
                2 { $global:memProcs }
                3 { $global:diskProcs }
                4 { $global:networkProcs }
            }
            $procsCount = if ($null -eq $activeProcs) { 0 } else { $activeProcs.Count }
            
            if ($key.Key -eq 'UpArrow') {
                if ($resMonSelectedIndex -gt 0) {
                    $resMonSelectedIndex--
                    if ($resMonSelectedIndex -lt $resMonScrollOffset) { $resMonScrollOffset = $resMonSelectedIndex }
                    $needsTableRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($resMonSelectedIndex -lt ($procsCount - 1)) {
                    $resMonSelectedIndex++
                    if ($resMonSelectedIndex -ge ($resMonScrollOffset + $tableHeight)) {
                        $resMonScrollOffset = $resMonSelectedIndex - $tableHeight + 1
                    }
                    $needsTableRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $resMonSelectedIndex = [Math]::Max(0, $resMonSelectedIndex - $tableHeight)
                $resMonScrollOffset = [Math]::Max(0, $resMonScrollOffset - $tableHeight)
                if ($resMonSelectedIndex -lt $resMonScrollOffset) { $resMonSelectedIndex = $resMonScrollOffset }
                $needsTableRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $resMonSelectedIndex = [Math]::Min($procsCount - 1, $resMonSelectedIndex + $tableHeight)
                $resMonScrollOffset = [Math]::Min($procsCount - $tableHeight, $resMonScrollOffset + $tableHeight)
                if ($resMonScrollOffset -lt 0) { $resMonScrollOffset = 0 }
                if ($resMonSelectedIndex -ge ($resMonScrollOffset + $tableHeight)) {
                    $resMonSelectedIndex = $resMonScrollOffset + $tableHeight - 1
                }
                $needsTableRedraw = $true
            }
            elseif ($key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
            }
            elseif ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                $global:focusArea = if ($isShift) { 0 } else { 2 }
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 2) {
            # Summary
            if ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                $global:focusArea = if ($isShift) { 1 } else { 0 }
                $redrawAll = $true
            }
            elseif ($key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
            }
        }
    }
} finally {
    Stop-PerformanceDataCollector
    Restore-Console
}
