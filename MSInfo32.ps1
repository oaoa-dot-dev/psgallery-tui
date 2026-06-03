# PowerShell TUI System Information (MSInfo32) Main Driver
# Run this script to start the System Information console interface.
# Author: Antigravity

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

# --- STATIC CATEGORY HIERARCHY ---
function Build-MSInfoTree {
    $root = [PSCustomObject]@{ Id = "Summary"; Label = "System Summary"; IsLeaf = $false; Level = -1; IsExpanded = $true; Children = [System.Collections.ArrayList]::new(); Parent = $null }
    
    $hardware = [PSCustomObject]@{ Id = "Hardware"; Label = "Hardware Resources"; IsLeaf = $false; Level = 0; IsExpanded = $true; Parent = $root; Children = [System.Collections.ArrayList]::new() }
    $root.Children.Add($hardware) | Out-Null
    
    $hwNodes = @(
        [PSCustomObject]@{ Id = "Conflicts"; Label = "Conflicts/Sharing"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $hardware; Children = $null }
        [PSCustomObject]@{ Id = "DMA"; Label = "DMA"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $hardware; Children = $null }
        [PSCustomObject]@{ Id = "IO"; Label = "I/O"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $hardware; Children = $null }
        [PSCustomObject]@{ Id = "IRQs"; Label = "IRQs"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $hardware; Children = $null }
        [PSCustomObject]@{ Id = "Memory"; Label = "Memory"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $hardware; Children = $null }
    )
    foreach ($node in $hwNodes) { $hardware.Children.Add($node) | Out-Null }
    
    $components = [PSCustomObject]@{ Id = "Components"; Label = "Components"; IsLeaf = $false; Level = 0; IsExpanded = $true; Parent = $root; Children = [System.Collections.ArrayList]::new() }
    $root.Children.Add($components) | Out-Null
    
    $compNodes = @(
        [PSCustomObject]@{ Id = "Display"; Label = "Display"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $components; Children = $null }
        [PSCustomObject]@{ Id = "Sound"; Label = "Sound Device"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $components; Children = $null }
        [PSCustomObject]@{ Id = "Drives"; Label = "Storage - Drives"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $components; Children = $null }
        [PSCustomObject]@{ Id = "Disks"; Label = "Storage - Disks"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $components; Children = $null }
        [PSCustomObject]@{ Id = "Network"; Label = "Network - Adapter"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $components; Children = $null }
        [PSCustomObject]@{ Id = "USB"; Label = "USB"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $components; Children = $null }
    )
    foreach ($node in $compNodes) { $components.Children.Add($node) | Out-Null }
    
    $software = [PSCustomObject]@{ Id = "Software"; Label = "Software Environment"; IsLeaf = $false; Level = 0; IsExpanded = $true; Parent = $root; Children = [System.Collections.ArrayList]::new() }
    $root.Children.Add($software) | Out-Null
    
    $swNodes = @(
        [PSCustomObject]@{ Id = "Drivers"; Label = "System Drivers"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $software; Children = $null }
        [PSCustomObject]@{ Id = "Env"; Label = "Environment Variables"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $software; Children = $null }
        [PSCustomObject]@{ Id = "Tasks"; Label = "Running Tasks"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $software; Children = $null }
        [PSCustomObject]@{ Id = "Services"; Label = "Services"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $software; Children = $null }
        [PSCustomObject]@{ Id = "Startup"; Label = "Startup Programs"; IsLeaf = $true; Level = 1; IsExpanded = $false; Parent = $software; Children = $null }
    )
    foreach ($node in $swNodes) { $software.Children.Add($node) | Out-Null }
    
    return $root
}

# --- DYNAMIC WMI DATA QUERIES ---
function Load-CategoryData($catId) {
    $dataList = [System.Collections.ArrayList]::new()
    
    switch ($catId) {
        "Summary" {
            # OS details
            $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
            $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
            $bios = Get-CimInstance Win32_Bios -ErrorAction SilentlyContinue
            $proc = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue
            
            $summaryProps = @(
                @{ Item = "OS Name"; Value = $os.Caption }
                @{ Item = "Version"; Value = $os.Version }
                @{ Item = "OS Manufacturer"; Value = $os.Manufacturer }
                @{ Item = "System Name"; Value = [Environment]::MachineName }
                @{ Item = "System Manufacturer"; Value = $cs.Manufacturer }
                @{ Item = "System Model"; Value = $cs.Model }
                @{ Item = "System Type"; Value = $cs.SystemType }
                @{ Item = "Processor"; Value = $proc.Name }
                @{ Item = "BIOS Version/Date"; Value = $bios.SMBIOSBIOSVersion }
                @{ Item = "SMBIOS Version"; Value = $bios.SMBIOSMajorVersion.ToString() + "." + $bios.SMBIOSMinorVersion.ToString() }
                @{ Item = "Windows Directory"; Value = $os.WindowsDirectory }
                @{ Item = "System Directory"; Value = $os.SystemDirectory }
                @{ Item = "Boot Device"; Value = $os.BootDevice }
                @{ Item = "Locale"; Value = $os.Locale }
                @{ Item = "Total Physical Memory"; Value = Format-Bytes $cs.TotalPhysicalMemory }
                @{ Item = "Available Physical Memory"; Value = Format-Bytes $os.FreePhysicalMemory }
                @{ Item = "Total Virtual Memory"; Value = Format-Bytes ($os.TotalVirtualMemorySize * 1024) }
                @{ Item = "Available Virtual Memory"; Value = Format-Bytes ($os.FreeVirtualMemory * 1024) }
            )
            foreach ($p in $summaryProps) { $dataList.Add([PSCustomObject]$p) | Out-Null }
        }
        
        "Conflicts" {
            # List shared IRQs as conflicts example
            $irqs = Get-CimInstance Win32_IRQResource -ErrorAction SilentlyContinue | Group-Object IRQNumber
            $shared = $irqs | Where-Object { $_.Count -gt 1 }
            if ($shared) {
                foreach ($g in $shared) {
                    $devs = $g.Group | ForEach-Object { $_.Name } | Select-Object -Unique
                    $dataList.Add([PSCustomObject]@{ Resource = "IRQ " + $g.Name; Device = $devs -join ", " }) | Out-Null
                }
            } else {
                $dataList.Add([PSCustomObject]@{ Resource = "None"; Device = "No conflicts or sharing resource conflicts detected." }) | Out-Null
            }
        }
        
        "DMA" {
            $dmas = Get-CimInstance Win32_DMAChannel -ErrorAction SilentlyContinue | Sort-Object DMAChannel
            foreach ($d in $dmas) {
                $dataList.Add([PSCustomObject]@{ Channel = "Channel " + $d.DMAChannel; Device = $d.Name; Status = $d.Status }) | Out-Null
            }
        }
        
        "IO" {
            $ports = Get-CimInstance Win32_PortResource -ErrorAction SilentlyContinue | Select-Object -First 50
            foreach ($p in $ports) {
                $dataList.Add([PSCustomObject]@{ Address = $p.Name; Device = $p.Caption }) | Out-Null
            }
        }
        
        "IRQs" {
            $irqs = Get-CimInstance Win32_IRQResource -ErrorAction SilentlyContinue | Sort-Object IRQNumber
            foreach ($i in $irqs) {
                $dataList.Add([PSCustomObject]@{ IRQ = $i.IRQNumber; Device = $i.Name; Status = $i.Status }) | Out-Null
            }
        }
        
        "Memory" {
            $mems = Get-CimInstance Win32_DeviceMemoryAddress -ErrorAction SilentlyContinue | Select-Object -First 50
            foreach ($m in $mems) {
                $dataList.Add([PSCustomObject]@{ Address = $m.Name; Device = $m.Caption }) | Out-Null
            }
        }
        
        "Display" {
            $gpus = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue
            foreach ($gpu in $gpus) {
                $gpuProps = @(
                    @{ Item = "Name"; Value = $gpu.Name }
                    @{ Item = "Adapter RAM"; Value = Format-Bytes $gpu.AdapterRAM }
                    @{ Item = "Video Processor"; Value = $gpu.VideoProcessor }
                    @{ Item = "Driver Version"; Value = $gpu.DriverVersion }
                    @{ Item = "PNP Device ID"; Value = $gpu.PNPDeviceID }
                )
                foreach ($p in $gpuProps) { $dataList.Add([PSCustomObject]$p) | Out-Null }
            }
        }
        
        "Sound" {
            $sounds = Get-CimInstance Win32_SoundDevice -ErrorAction SilentlyContinue
            foreach ($snd in $sounds) {
                $sndProps = @(
                    @{ Item = "Device Name"; Value = $snd.Name }
                    @{ Item = "Manufacturer"; Value = $snd.Manufacturer }
                    @{ Item = "Status"; Value = $snd.Status }
                    @{ Item = "PNP Device ID"; Value = $snd.PNPDeviceID }
                )
                foreach ($p in $sndProps) { $dataList.Add([PSCustomObject]$p) | Out-Null }
            }
        }
        
        "Drives" {
            $disks = Get-CimInstance Win32_LogicalDisk -ErrorAction SilentlyContinue
            foreach ($d in $disks) {
                $dataList.Add([PSCustomObject]@{
                    Drive = $d.DeviceID
                    Description = $d.Description
                    VolumeName = $d.VolumeName
                    FileSystem = $d.FileSystem
                    Size = $d.Size
                    FreeSpace = $d.FreeSpace
                }) | Out-Null
            }
        }
        
        "Disks" {
            $drives = Get-CimInstance Win32_DiskDrive -ErrorAction SilentlyContinue
            foreach ($drv in $drives) {
                $dataList.Add([PSCustomObject]@{
                    Model = $drv.Model
                    Size = $drv.Size
                    Partitions = $drv.Partitions
                    MediaType = $drv.MediaType
                }) | Out-Null
            }
        }
        
        "Network" {
            $adapters = Get-CimInstance Win32_NetworkAdapter -ErrorAction SilentlyContinue | Where-Object { $_.PhysicalAdapter }
            foreach ($adp in $adapters) {
                $dataList.Add([PSCustomObject]@{
                    Adapter = $adp.Name
                    Type = $adp.AdapterType
                    MACAddress = $adp.MACAddress
                    Speed = $adp.Speed
                }) | Out-Null
            }
        }
        
        "USB" {
            $usbs = Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | 
                    Where-Object { $_.Service -like "*usb*" -or $_.PNPClass -eq "USBDevice" } |
                    Select-Object -First 50
            foreach ($u in $usbs) {
                $dataList.Add([PSCustomObject]@{ DeviceName = $u.Name; Manufacturer = $u.Manufacturer; Status = $u.Status }) | Out-Null
            }
        }
        
        "Drivers" {
            $drivers = Get-CimInstance Win32_SystemDriver -ErrorAction SilentlyContinue | Select-Object -First 100
            foreach ($d in $drivers) {
                $dataList.Add([PSCustomObject]@{ Name = $d.Name; Description = $d.DisplayName; State = $d.State; StartMode = $d.StartMode }) | Out-Null
            }
        }
        
        "Env" {
            $envs = [Environment]::GetEnvironmentVariables().GetEnumerator() | Sort-Object Name
            foreach ($e in $envs) {
                $dataList.Add([PSCustomObject]@{ Variable = $e.Name; Value = $e.Value }) | Out-Null
            }
        }
        
        "Tasks" {
            $procs = Get-Process | Where-Object { $_.Path } | Sort-Object Name | Select-Object -First 100
            foreach ($p in $procs) {
                $dataList.Add([PSCustomObject]@{ ProcessName = $p.Name; PID = $p.Id; WorkingSet = $p.WorkingSet64; Path = $p.Path }) | Out-Null
            }
        }
        
        "Services" {
            $services = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Select-Object -First 100
            foreach ($s in $services) {
                $dataList.Add([PSCustomObject]@{ DisplayName = $s.DisplayName; Name = $s.Name; State = $s.State; StartMode = $s.StartMode }) | Out-Null
            }
        }
        
        "Startup" {
            $startups = Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue
            foreach ($s in $startups) {
                $dataList.Add([PSCustomObject]@{ Program = $s.Name; Command = $s.Command; User = $s.User; Location = $s.Location }) | Out-Null
            }
        }
    }
    
    return $dataList
}

# --- COLUMNS CONFIG MAP ---
function Get-ColumnsConfig($catId) {
    switch ($catId) {
        "Summary"   { return @(@{ Label = "Item"; Prop = "Item"; Align = "Left"; Width = 25 }, @{ Label = "Value"; Prop = "Value"; Align = "Left"; Width = 40 }) }
        "Conflicts" { return @(@{ Label = "Resource"; Prop = "Resource"; Align = "Left"; Width = 20 }, @{ Label = "Device"; Prop = "Device"; Align = "Left"; Width = 45 }) }
        "DMA"       { return @(@{ Label = "Channel"; Prop = "Channel"; Align = "Left"; Width = 15 }, @{ Label = "Device"; Prop = "Device"; Align = "Left"; Width = 30 }, @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }) }
        "IO"        { return @(@{ Label = "I/O Port Range"; Prop = "Address"; Align = "Left"; Width = 25 }, @{ Label = "Device"; Prop = "Device"; Align = "Left"; Width = 40 }) }
        "IRQs"      { return @(@{ Label = "IRQ Number"; Prop = "IRQ"; Align = "Left"; Width = 15 }, @{ Label = "Device"; Prop = "Device"; Align = "Left"; Width = 35 }, @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }) }
        "Memory"    { return @(@{ Label = "Memory Range"; Prop = "Address"; Align = "Left"; Width = 25 }, @{ Label = "Device"; Prop = "Device"; Align = "Left"; Width = 40 }) }
        "Display"   { return @(@{ Label = "Property"; Prop = "Item"; Align = "Left"; Width = 20 }, @{ Label = "Value"; Prop = "Value"; Align = "Left"; Width = 45 }) }
        "Sound"     { return @(@{ Label = "Property"; Prop = "Item"; Align = "Left"; Width = 20 }, @{ Label = "Value"; Prop = "Value"; Align = "Left"; Width = 45 }) }
        "Drives"    {
            return @(
                @{ Label = "Drive"; Prop = "Drive"; Align = "Left"; Width = 8 }
                @{ Label = "Description"; Prop = "Description"; Align = "Left"; Width = 15 }
                @{ Label = "Volume Name"; Prop = "VolumeName"; Align = "Left"; Width = 15 }
                @{ Label = "FS"; Prop = "FileSystem"; Align = "Left"; Width = 8 }
                @{ Label = "Size"; Prop = "Size"; Align = "Right"; Width = 12; Format = "Bytes" }
                @{ Label = "Free Space"; Prop = "FreeSpace"; Align = "Right"; Width = 12; Format = "Bytes" }
            )
        }
        "Disks" {
            return @(
                @{ Label = "Disk Model"; Prop = "Model"; Align = "Left"; Width = 28 }
                @{ Label = "Size"; Prop = "Size"; Align = "Right"; Width = 12; Format = "Bytes" }
                @{ Label = "Partitions"; Prop = "Partitions"; Align = "Right"; Width = 12 }
                @{ Label = "Media Type"; Prop = "MediaType"; Align = "Left"; Width = 18 }
            )
        }
        "Network" {
            return @(
                @{ Label = "Adapter Name"; Prop = "Adapter"; Align = "Left"; Width = 28 }
                @{ Label = "Type"; Prop = "Type"; Align = "Left"; Width = 15 }
                @{ Label = "MAC Address"; Prop = "MACAddress"; Align = "Left"; Width = 18 }
                @{ Label = "Speed"; Prop = "Speed"; Align = "Right"; Width = 12; Format = "Decimal" }
            )
        }
        "USB"      { return @(@{ Label = "USB Device Name"; Prop = "DeviceName"; Align = "Left"; Width = 30 }, @{ Label = "Manufacturer"; Prop = "Manufacturer"; Align = "Left"; Width = 20 }, @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }) }
        "Drivers"  { return @(@{ Label = "Driver Name"; Prop = "Name"; Align = "Left"; Width = 15 }, @{ Label = "Description"; Prop = "Description"; Align = "Left"; Width = 30 }, @{ Label = "State"; Prop = "State"; Align = "Left"; Width = 12 }, @{ Label = "Start Mode"; Prop = "StartMode"; Align = "Left"; Width = 12 }) }
        "Env"      { return @(@{ Label = "Variable Name"; Prop = "Variable"; Align = "Left"; Width = 22 }, @{ Label = "Value"; Prop = "Value"; Align = "Left"; Width = 40 }) }
        "Tasks" {
            return @(
                @{ Label = "Task Name"; Prop = "ProcessName"; Align = "Left"; Width = 15 }
                @{ Label = "PID"; Prop = "PID"; Align = "Right"; Width = 8 }
                @{ Label = "Working Set"; Prop = "WorkingSet"; Align = "Right"; Width = 12; Format = "Bytes" }
                @{ Label = "Path"; Prop = "Path"; Align = "Left"; Width = 35 }
            )
        }
        "Services" { return @(@{ Label = "Display Name"; Prop = "DisplayName"; Align = "Left"; Width = 25 }, @{ Label = "Name"; Prop = "Name"; Align = "Left"; Width = 15 }, @{ Label = "State"; Prop = "State"; Align = "Left"; Width = 10 }, @{ Label = "Start Mode"; Prop = "StartMode"; Align = "Left"; Width = 12 }) }
        "Startup"  { return @(@{ Label = "Program"; Prop = "Program"; Align = "Left"; Width = 15 }, @{ Label = "Command"; Prop = "Command"; Align = "Left"; Width = 30 }, @{ Label = "User"; Prop = "User"; Align = "Left"; Width = 12 }, @{ Label = "Location"; Prop = "Location"; Align = "Left"; Width = 15 }) }
        default    { return @(@{ Label = "Item"; Prop = "Item"; Align = "Left"; Width = 20 }, @{ Label = "Value"; Prop = "Value"; Align = "Left"; Width = 40 }) }
    }
}

# --- STATE VARIABLES ---
$rootNode = Build-MSInfoTree
$treeVisibleNodes = Get-VisibleNodes $rootNode
$treeSelectedIndex = 0
$treeScrollOffset = 0

$activeNode = $treeVisibleNodes[$treeSelectedIndex]
$statusText = "Loading details for System Summary..."
$loadedDetails = Load-CategoryData $activeNode.Id
$activeCols = Get-ColumnsConfig $activeNode.Id

$tableSelectedIndex = 0
$tableScrollOffset = 0

$global:focusArea = 0 # 0: Tree, 1: Table

$width = [Console]::WindowWidth
$height = [Console]::WindowHeight
Update-LayoutDimensions $width $height

Initialize-Console
[Console]::Write("$ESC[2J")

$redrawAll = $true
$needsTreeRedraw = $true
$needsTableRedraw = $true
$needsStatusRedraw = $true
$statusText = "Ready. Use Arrow keys to navigate categories. Tab to focus details."

try {
    while ($true) {
        # 1. Resize Check
        $newWidth = [Console]::WindowWidth
        $newHeight = [Console]::WindowHeight
        if ($newWidth -ne $width -or $newHeight -ne $height) {
            $width = $newWidth
            $height = $newHeight
            Update-LayoutDimensions $width $height
            [Console]::Write("$ESC[2J")
            $redrawAll = $true
        }
        
        # 2. Redraw Components
        if ($redrawAll) {
            $rightWidth = $width - $global:leftWidth - 4
            # We don't have a bottom details splitter, so HasHorizontalDivider = $false
            Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "CATEGORIES" "SYSTEM INFORMATION VALUES" "" -HasHorizontalDivider $false
            Draw-Menu $width @("Enter: Select", "Ctrl+Q: Exit")
            $needsTreeRedraw = $true
            $needsTableRedraw = $true
            $needsStatusRedraw = $true
            $redrawAll = $false
        }
        
        if ($needsTreeRedraw) {
            Draw-TreeView $treeVisibleNodes $treeSelectedIndex $treeScrollOffset $global:leftWidth ($height - 4) ($global:focusArea -eq 0)
            $needsTreeRedraw = $false
        }
        
        if ($needsTableRedraw) {
            $rightWidth = $width - $global:leftWidth - 4
            
            # Dynamically size columns to fill the table panel
            # We locate the last column and make it fill the rest of the space
            $totalW = 0
            for ($i = 0; $i -lt ($activeCols.Count - 1); $i++) {
                $totalW += $activeCols[$i].Width + 1
            }
            $lastCol = $activeCols[-1]
            $lastCol.Width = $rightWidth - $totalW - 1
            if ($lastCol.Width -lt 10) { $lastCol.Width = 10 }
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $activeCols $rightWidth
            # Details view occupies full right height
            $tableHeight = $height - 5
            Draw-TableRows $loadedDetails $tableSelectedIndex $tableScrollOffset $activeCols ($global:leftWidth + 2) 3 $rightWidth $tableHeight ($global:focusArea -eq 1)
            $needsTableRedraw = $false
        }
        
        if ($needsStatusRedraw) {
            $focusTxt = if ($global:focusArea -eq 0) { "Tree View" } else { "Details Table" }
            Draw-Status $statusText $focusTxt "Tab: Switch Pane" $width $height
            $needsStatusRedraw = $false
        }
        
        Set-Cursor 0 0
        
        # 3. Read Key Input
        if (-not [Console]::KeyAvailable) {
            Start-Sleep -Milliseconds 20
            continue
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl) {
            if ($key.Key -eq 'Q') {
                break
            }
        }
        
        # --- FOCUS NAVIGATION ---
        if ($global:focusArea -eq 0) {
            # Tree View
            $node = $treeVisibleNodes[$treeSelectedIndex]
            
            if ($key.Key -eq 'UpArrow') {
                if ($treeSelectedIndex -gt 0) {
                    $treeSelectedIndex--
                    if ($treeSelectedIndex -lt $treeScrollOffset) { $treeScrollOffset = $treeSelectedIndex }
                    $needsTreeRedraw = $true
                    
                    if ($treeVisibleNodes[$treeSelectedIndex].IsLeaf -or $treeVisibleNodes[$treeSelectedIndex].Id -eq 'Summary') {
                        $activeNode = $treeVisibleNodes[$treeSelectedIndex]
                        $statusText = "Loading details for $($activeNode.Label)..."
                        $needsStatusRedraw = $true
                        Draw-Status $statusText "" "" $width $height
                        $loadedDetails = Load-CategoryData $activeNode.Id
                        $activeCols = Get-ColumnsConfig $activeNode.Id
                        $tableSelectedIndex = 0
                        $tableScrollOffset = 0
                        $needsTableRedraw = $true
                        $statusText = "Loaded $($activeNode.Label)."
                    }
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($treeSelectedIndex -lt ($treeVisibleNodes.Count - 1)) {
                    $treeSelectedIndex++
                    $treeHeight = $height - 4
                    if ($treeSelectedIndex -ge ($treeScrollOffset + $treeHeight)) {
                        $treeScrollOffset = $treeSelectedIndex - $treeHeight + 1
                    }
                    $needsTreeRedraw = $true
                    
                    if ($treeVisibleNodes[$treeSelectedIndex].IsLeaf -or $treeVisibleNodes[$treeSelectedIndex].Id -eq 'Summary') {
                        $activeNode = $treeVisibleNodes[$treeSelectedIndex]
                        $statusText = "Loading details for $($activeNode.Label)..."
                        $needsStatusRedraw = $true
                        Draw-Status $statusText "" "" $width $height
                        $loadedDetails = Load-CategoryData $activeNode.Id
                        $activeCols = Get-ColumnsConfig $activeNode.Id
                        $tableSelectedIndex = 0
                        $tableScrollOffset = 0
                        $needsTableRedraw = $true
                        $statusText = "Loaded $($activeNode.Label)."
                    }
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $treeHeight = $height - 4
                $treeSelectedIndex = [Math]::Max(0, $treeSelectedIndex - $treeHeight)
                $treeScrollOffset = [Math]::Max(0, $treeScrollOffset - $treeHeight)
                if ($treeSelectedIndex -lt $treeScrollOffset) { $treeSelectedIndex = $treeScrollOffset }
                $needsTreeRedraw = $true
                
                if ($treeVisibleNodes[$treeSelectedIndex].IsLeaf -or $treeVisibleNodes[$treeSelectedIndex].Id -eq 'Summary') {
                    $activeNode = $treeVisibleNodes[$treeSelectedIndex]
                    $loadedDetails = Load-CategoryData $activeNode.Id
                    $activeCols = Get-ColumnsConfig $activeNode.Id
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $needsTableRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageDown') {
                $treeHeight = $height - 4
                $treeSelectedIndex = [Math]::Min($treeVisibleNodes.Count - 1, $treeSelectedIndex + $treeHeight)
                $treeScrollOffset = [Math]::Min($treeVisibleNodes.Count - $treeHeight, $treeScrollOffset + $treeHeight)
                if ($treeScrollOffset -lt 0) { $treeScrollOffset = 0 }
                if ($treeSelectedIndex -ge ($treeScrollOffset + $treeHeight)) {
                    $treeSelectedIndex = $treeScrollOffset + $treeHeight - 1
                }
                $needsTreeRedraw = $true
                
                if ($treeVisibleNodes[$treeSelectedIndex].IsLeaf -or $treeVisibleNodes[$treeSelectedIndex].Id -eq 'Summary') {
                    $activeNode = $treeVisibleNodes[$treeSelectedIndex]
                    $loadedDetails = Load-CategoryData $activeNode.Id
                    $activeCols = Get-ColumnsConfig $activeNode.Id
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $needsTableRedraw = $true
                }
            }
            elseif ($key.Key -eq 'RightArrow') {
                if (-not $node.IsLeaf -and -not $node.IsExpanded) {
                    $node.IsExpanded = $true
                    $treeVisibleNodes = Get-VisibleNodes $rootNode
                    $needsTreeRedraw = $true
                    $statusText = "Expanded $($node.Label)."
                    $needsStatusRedraw = $true
                }
            }
            elseif ($key.Key -eq 'LeftArrow') {
                if (-not $node.IsLeaf -and $node.IsExpanded) {
                    $node.IsExpanded = $false
                    $treeVisibleNodes = Get-VisibleNodes $rootNode
                    $needsTreeRedraw = $true
                    $statusText = "Collapsed $($node.Label)."
                    $needsStatusRedraw = $true
                }
                elseif ($null -ne $node.Parent -and $node.Parent.Id -ne 'Summary') {
                    $parentIndex = $treeVisibleNodes.IndexOf($node.Parent)
                    if ($parentIndex -ge 0) {
                        $treeSelectedIndex = $parentIndex
                        if ($treeSelectedIndex -lt $treeScrollOffset) { $treeScrollOffset = $treeSelectedIndex }
                        $needsTreeRedraw = $true
                    }
                }
            }
            elseif ($key.Key -eq 'Enter') {
                if ($node.IsLeaf -or $node.Id -eq 'Summary') {
                    $activeNode = $node
                    $statusText = "Loading details for $($activeNode.Label)..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "" "" $width $height
                    
                    $loadedDetails = Load-CategoryData $activeNode.Id
                    $activeCols = Get-ColumnsConfig $activeNode.Id
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    
                    $global:focusArea = 1
                    $statusText = "Loaded $($activeNode.Label)."
                    $redrawAll = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                if ($loadedDetails.Count -gt 0) {
                    $global:focusArea = 1
                    $redrawAll = $true
                }
            }
        }
        elseif ($global:focusArea -eq 1) {
            # Table View
            $tableHeight = $height - 5
            
            if ($key.Key -eq 'UpArrow') {
                if ($tableSelectedIndex -gt 0) {
                    $tableSelectedIndex--
                    if ($tableSelectedIndex -lt $tableScrollOffset) { $tableScrollOffset = $tableSelectedIndex }
                    $needsTableRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($tableSelectedIndex -lt ($loadedDetails.Count - 1)) {
                    $tableSelectedIndex++
                    if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                        $tableScrollOffset = $tableSelectedIndex - $tableHeight + 1
                    }
                    $needsTableRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $tableSelectedIndex = [Math]::Max(0, $tableSelectedIndex - $tableHeight)
                $tableScrollOffset = [Math]::Max(0, $tableScrollOffset - $tableHeight)
                if ($tableSelectedIndex -lt $tableScrollOffset) { $tableSelectedIndex = $tableScrollOffset }
                $needsTableRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $tableSelectedIndex = [Math]::Min($loadedDetails.Count - 1, $tableSelectedIndex + $tableHeight)
                $tableScrollOffset = [System.Math]::Min($loadedDetails.Count - $tableHeight, $tableScrollOffset + $tableHeight)
                if ($tableScrollOffset -lt 0) { $tableScrollOffset = 0 }
                if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                    $tableSelectedIndex = $tableScrollOffset + $tableHeight - 1
                }
                $needsTableRedraw = $true
            }
            elseif ($key.Key -eq 'Escape' -or $key.Key -eq 'Tab') {
                $global:focusArea = 0
                $redrawAll = $true
            }
        }
    }
} finally {
    Restore-Console
}

