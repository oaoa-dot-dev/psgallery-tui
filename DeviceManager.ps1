# PowerShell TUI Device Manager Main Driver
# Run this script to start the Device Manager console interface.
# Author: Antigravity

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

# --- DEVICE UTILITIES ---

function Get-DevicesAndTree($byConnection, $showHidden) {
    # 1. Fetch devices
    $devices = Get-PnpDevice -ErrorAction SilentlyContinue
    if (-not $showHidden) {
        $devices = $devices | Where-Object { $_.Present }
    }
    
    $computerName = [Environment]::MachineName
    $rootNode = @{
        Id = 'ComputerRoot'
        Label = "$computerName (Local Computer)"
        IsLeaf = $false
        IsExpanded = $true
        Children = [System.Collections.ArrayList]::new()
        Level = -1
        Device = $null
    }
    
    if ($byConnection) {
        # 2. Build tree by connection
        # Query parents
        $parentProps = $devices | Get-PnpDeviceProperty -KeyName DEVPKEY_Device_Parent -ErrorAction SilentlyContinue
        $parentMap = @{}
        foreach ($prop in $parentProps) {
            $parentMap[$prop.InstanceId] = $prop.Data
        }
        
        # Create node list
        $nodes = @{}
        foreach ($dev in $devices) {
            $label = if ($dev.FriendlyName) { $dev.FriendlyName } else { $dev.InstanceId }
            if ($dev.Problem -eq 22) {
                $label = "[x] " + $label + " [Disabled]"
            }
            $nodes[$dev.InstanceId] = @{
                Id = $dev.InstanceId
                Label = $label
                IsLeaf = $true # default to leaf, will clear if children added
                IsExpanded = $false
                Children = [System.Collections.ArrayList]::new()
                Level = 0
                Device = $dev
                IsDisabled = ($dev.Problem -eq 22)
                IsHidden = (-not $dev.Present)
            }
        }
        
        # Assemble hierarchy
        foreach ($id in $nodes.Keys) {
            $node = $nodes[$id]
            $parentID = $parentMap[$id]
            
            if ($parentID -and $nodes.ContainsKey($parentID)) {
                $parentNode = $nodes[$parentID]
                $parentNode.IsLeaf = $false
                $node.Parent = $parentNode
                $parentNode.Children.Add($node) | Out-Null
            } else {
                $node.Parent = $rootNode
                $rootNode.Children.Add($node) | Out-Null
            }
        }
    } else {
        # 3. Build tree by type (group by class with friendly devmgmt.msc category names)
        $classFriendlyNames = @{
            'AudioEndpoint'    = 'Audio inputs and outputs'
            'Battery'          = 'Batteries'
            'Biometric'        = 'Biometric devices'
            'Bluetooth'        = 'Bluetooth'
            'Camera'           = 'Cameras'
            'Computer'         = 'Computer'
            'DiskDrive'        = 'Disk drives'
            'Display'          = 'Display adapters'
            'CDROM'            = 'DVD/CD-ROM drives'
            'FloppyDisk'       = 'Floppy disk drives'
            'FDC'              = 'Floppy disk controllers'
            'GPS'              = 'GPS devices'
            'HIDClass'         = 'Human Interface Devices'
            'Image'            = 'Imaging devices'
            'Keyboard'         = 'Keyboards'
            'Media'            = 'Sound, video and game controllers'
            'Monitor'          = 'Monitors'
            'Mouse'            = 'Mice and other pointing devices'
            'MTD'              = 'Memory technology devices'
            'Net'              = 'Network adapters'
            'Ports'            = 'Ports (COM & LPT)'
            'Printer'          = 'Printers'
            'PrintQueue'       = 'Print queues'
            'Processor'        = 'Processors'
            'SCSIAdapter'      = 'Storage controllers'
            'SecurityDevices'  = 'Security devices'
            'Sensor'           = 'Sensors'
            'SmartCardReader'  = 'Smart card readers'
            'SoftwareDevice'   = 'Software devices'
            'System'           = 'System devices'
            'USB'              = 'Universal Serial Bus controllers'
            'USBDevice'        = 'Universal Serial Bus devices'
            'Volume'           = 'Volumes'
            'VolumeSnapshot'   = 'Volume shadow copies'
            'WSDPrintDevice'   = 'WSD Print Devices'
        }
        
        $classes = $devices | Group-Object Class
        $classNodes = [System.Collections.ArrayList]::new()
        
        foreach ($group in $classes) {
            $rawClass = $group.Name
            $classLabel = if ($rawClass) {
                if ($classFriendlyNames.ContainsKey($rawClass)) {
                    $classFriendlyNames[$rawClass]
                } else {
                    $rawClass
                }
            } else {
                "Unknown"
            }
            
            $classNode = @{
                Id = "Class-$classLabel"
                Label = $classLabel
                IsLeaf = $false
                IsExpanded = $false
                Children = [System.Collections.ArrayList]::new()
                Level = 0
                Parent = $rootNode
                Device = $null
            }
            
            foreach ($dev in $group.Group) {
                $label = if ($dev.FriendlyName) { $dev.FriendlyName } else { $dev.InstanceId }
                if ($dev.Problem -eq 22) {
                    $label = "[x] " + $label + " [Disabled]"
                }
                $devNode = @{
                    Id = $dev.InstanceId
                    Label = $label
                    IsLeaf = $true
                    Level = 1
                    Parent = $classNode
                    Device = $dev
                    IsDisabled = ($dev.Problem -eq 22)
                    IsHidden = (-not $dev.Present)
                }
                $classNode.Children.Add($devNode) | Out-Null
            }
            
            $classNodes.Add($classNode) | Out-Null
        }
        
        # Sort classes alphabetically by friendly labels
        $sortedClasses = $classNodes | Sort-Object { $_.Label }
        foreach ($cNode in $sortedClasses) {
            $rootNode.Children.Add($cNode) | Out-Null
        }
    }
    
    # Sort children alphabetically
    function Sort-NodeChildren($n) {
        if ($n.Children -and $n.Children.Count -gt 0) {
            $sorted = $n.Children | Sort-Object Label
            $n.Children.Clear()
            foreach ($child in $sorted) {
                $n.Children.Add($child) | Out-Null
                $child.Level = $n.Level + 1
                Sort-NodeChildren $child
            }
        }
    }
    
    Sort-NodeChildren $rootNode
    return $rootNode
}

function Get-DeviceDetails($dev) {
    if ($null -eq $dev) {
        return @("No device selected.")
    }
    
    # Fetch driver properties dynamically for the selected device
    $props = Get-PnpDeviceProperty -InstanceId $dev.InstanceId -ErrorAction SilentlyContinue
    $driverVersion = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverVersion' }).Data
    $driverDate = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverDate' }).Data
    $driverProvider = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverProvider' }).Data
    $driverInf = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverInfPath' }).Data
    
    $lines = [System.Collections.ArrayList]::new()
    $lines.Add("Device Information") | Out-Null
    $lines.Add("──────────────────") | Out-Null
    $statusStr = if ($dev.Problem -eq 22) { "Disabled" } else { $dev.Status }
    $lines.Add("Name:         $($dev.FriendlyName)") | Out-Null
    $lines.Add("Class:        $($dev.Class) ($($dev.ClassGuid))") | Out-Null
    $lines.Add("Instance ID:  $($dev.InstanceId)") | Out-Null
    $lines.Add("Status:       $statusStr (Problem Code: $($dev.Problem))") | Out-Null
    $lines.Add("Manufacturer: $($dev.Manufacturer)") | Out-Null
    $lines.Add("Service:      $($dev.Service)") | Out-Null
    $lines.Add("") | Out-Null
    $lines.Add("Driver Details") | Out-Null
    $lines.Add("──────────────") | Out-Null
    $lines.Add("Provider:     $driverProvider") | Out-Null
    $lines.Add("Version:      $driverVersion") | Out-Null
    $lines.Add("Driver Date:  $driverDate") | Out-Null
    $lines.Add("INF Path:     $driverInf") | Out-Null
    $lines.Add("") | Out-Null
    
    $hwIds = if ($dev.HardwareID) { $dev.HardwareID -join ", " } else { "None" }
    $lines.Add("Hardware IDs: $hwIds") | Out-Null
    
    return $lines
}

# --- DEVICE PROPERTIES DIALOG ---
function Show-DevicePropertiesDialog($dev, $screenWidth, $screenHeight) {
    if ($null -eq $dev) { return }
    
    $boxW = 70
    $boxH = 17
    $boxX = [int](($screenWidth - $boxW) / 2)
    $boxY = [int](($screenHeight - $boxH) / 2)
    if ($boxY -lt 1) { $boxY = 1 }
    if ($boxX -lt 0) { $boxX = 0 }
    
    $reset = Get-ANSIColor 'Reset'
    
    # Fetch driver properties
    $props = Get-PnpDeviceProperty -InstanceId $dev.InstanceId -ErrorAction SilentlyContinue
    $driverVersion = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverVersion' }).Data
    if ($null -eq $driverVersion) { $driverVersion = "Not Available" }
    $driverDate = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverDate' }).Data
    if ($null -eq $driverDate) { $driverDate = "Not Available" }
    $driverProvider = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverProvider' }).Data
    if ($null -eq $driverProvider) { $driverProvider = "Not Available" }
    $driverInf = ($props | Where-Object { $_.KeyName -eq 'DEVPKEY_Device_DriverInfPath' }).Data
    if ($null -eq $driverInf) { $driverInf = "Not Available" }
    $hwIds = @(if ($dev.HardwareID) { $dev.HardwareID } else { "None" })
    
    $tabs = @("General", "Driver", "Details")
    $currentTab = 0
    
    while ($true) {
        # 1. Draw outer frame
        $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
        $midB = "║" + (" " * ($boxW - 2)) + "║"
        $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
        
        Write-At $boxX $boxY $topB 'White'
        for ($i = 1; $i -lt ($boxH - 1); $i++) {
            Write-At $boxX ($boxY + $i) $midB 'White'
        }
        Write-At $boxX ($boxY + $boxH - 1) $botB 'White'
        
        # Window Title
        $titleText = " $($dev.FriendlyName) Properties "
        if ($titleText.Length -gt ($boxW - 4)) { $titleText = $titleText.Substring(0, $boxW - 7) + "... " }
        $titleX = $boxX + [int](($boxW - $titleText.Length) / 2)
        Write-At $titleX $boxY $titleText 'SelectedActive'
        
        # 2. Draw Tabs
        $tabX = $boxX + 4
        $tabY = $boxY + 2
        for ($t = 0; $t -lt $tabs.Length; $t++) {
            $tabLabel = "  $($tabs[$t])  "
            if ($t -eq $currentTab) {
                Write-At $tabX $tabY $tabLabel 'SelectedActive'
            } else {
                Write-At $tabX $tabY $tabLabel 'Header'
            }
            $tabX += $tabLabel.Length + 2
        }
        
        # Divider below tabs
        Write-At ($boxX + 2) ($boxY + 3) ("─" * ($boxW - 4)) 'Gray'
        
        # 3. Draw Tab Content
        $contentY = $boxY + 5
        switch ($currentTab) {
            0 { # General
                $statusStr = if ($dev.Problem -eq 22) { "Disabled" } else { $dev.Status }
                Write-At ($boxX + 4) ($contentY + 0) "Device Type:    $($dev.Class)" 'White'
                Write-At ($boxX + 4) ($contentY + 1) "Manufacturer:   $($dev.Manufacturer)" 'White'
                Write-At ($boxX + 4) ($contentY + 2) "Status:         $statusStr" 'White'
                
                $probCode = if ($dev.Problem -eq 22) {
                    "This device is disabled. (Code 22)"
                } elseif ($dev.Problem -ne 0) {
                    "This device has a problem (Code $($dev.Problem))."
                } else {
                    "This device is working properly."
                }
                Write-At ($boxX + 4) ($contentY + 4) "Device Status:" 'Gray'
                # Status box
                Write-At ($boxX + 4) ($contentY + 5) "┌────────────────────────────────────────────────────────────┐" 'Gray'
                $paddedProb = "  $probCode".PadRight(60).Substring(0, 60)
                Write-At ($boxX + 4) ($contentY + 6) "│$paddedProb│" 'Gray'
                Write-At ($boxX + 4) ($contentY + 7) "└────────────────────────────────────────────────────────────┘" 'Gray'
            }
            1 { # Driver
                Write-At ($boxX + 4) ($contentY + 0) "Driver Provider:  $driverProvider" 'White'
                Write-At ($boxX + 4) ($contentY + 1) "Driver Date:      $driverDate" 'White'
                Write-At ($boxX + 4) ($contentY + 2) "Driver Version:   $driverVersion" 'White'
                Write-At ($boxX + 4) ($contentY + 3) "INF Name:         $driverInf" 'White'
            }
            2 { # Details (Hardware IDs)
                Write-At ($boxX + 4) ($contentY + 0) "Hardware IDs:" 'Gray'
                for ($h = 0; $h -lt 5; $h++) {
                    $idLine = ""
                    if ($h -lt $hwIds.Count) { $idLine = [string]$hwIds[$h] }
                    $paddedId = $idLine.PadRight($boxW - 10).Substring(0, $boxW - 10)
                    Write-At ($boxX + 4) ($contentY + 2 + $h) $paddedId 'White'
                }
            }
        }
        
        # 4. Draw Footer
        Write-At ($boxX + 2) ($boxY + $boxH - 3) ("─" * ($boxW - 4)) 'Gray'
        Write-At ($boxX + 2) ($boxY + $boxH - 2) " [Left/Right] Switch Tabs | [Enter/Esc] Close properties" 'Header'
        
        # Read Key
        $key = [Console]::ReadKey($true)
        if ($key.Key -eq 'Escape' -or $key.Key -eq 'Enter') {
            break
        }
        elseif ($key.Key -eq 'LeftArrow') {
            $currentTab = ($currentTab - 1 + $tabs.Length) % $tabs.Length
        }
        elseif ($key.Key -eq 'RightArrow') {
            $currentTab = ($currentTab + 1) % $tabs.Length
        }
    }
}

# --- STATE VARIABLES ---
$byConnection = $false
$showHidden = $false

$statusText = "Loading device manager tree..."
$width = [Console]::WindowWidth
$height = [Console]::WindowHeight
Update-LayoutDimensions $width $height
$global:leftWidth = $width - 4

# Tree State
$rootNode = Get-DevicesAndTree $byConnection $showHidden
$treeVisibleNodes = Get-VisibleNodes $rootNode
$treeSelectedIndex = 0
$treeScrollOffset = 0

# Details State
$selectedNode = $treeVisibleNodes[$treeSelectedIndex]
$detailLines = Get-DeviceDetails $selectedNode.Device
$detailsScrollOffset = 0

$global:focusArea = 0 # 0: Tree, 1: Details

Initialize-Console
[Console]::Write("$ESC[2J")

$redrawAll = $true
$needsTreeRedraw = $true
$needsDetailsRedraw = $true
$needsStatusRedraw = $true
$statusText = "Ready. Use arrows to browse devices. Press Shift+V for View settings."

try {
    while ($true) {
        # 1. Resize Check
        $newWidth = [Console]::WindowWidth
        $newHeight = [Console]::WindowHeight
        if ($newWidth -ne $width -or $newHeight -ne $height) {
            $width = $newWidth
            $height = $newHeight
            Update-LayoutDimensions $width $height
            $global:leftWidth = $width - 4
            
            $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
            $detailLines = Get-DeviceDetails $selectedNode.Device
            
            [Console]::Write("$ESC[2J")
            $redrawAll = $true
        }
        
        # 2. Redraw Components
        if ($redrawAll) {
            # Draw borders for the entire screen width
            Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "DEVICES TREE" "" "" -HasVerticalDivider $false -HasHorizontalDivider $false
            Draw-Menu $width @("Shift+V: View", "Shift+U: Update", "Shift+D: Disable", "Shift+E: Enable", "Shift+X: Uninstall", "Shift+S: Scan", "P/Enter: Prop", "Ctrl+Q: Exit")
            $needsTreeRedraw = $true
            $needsStatusRedraw = $true
            $redrawAll = $false
        }
        
        if ($needsTreeRedraw) {
            Draw-TreeView $treeVisibleNodes $treeSelectedIndex $treeScrollOffset $global:leftWidth ($height - 4) $true
            $needsTreeRedraw = $false
        }
        
        if ($needsStatusRedraw) {
            Draw-Status $statusText "Device Manager" "Enter: Properties / Toggle │ V: View" $width $height
            $needsStatusRedraw = $false
        }
        
        Set-Cursor 0 0
        
        # 3. Input Handling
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
        
        # Bottom layout shortcuts check
        $char = $key.KeyChar.ToString().ToUpper()
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isShift -and $key.Key -eq 'V') {
            # --- VIEW DIALOG MENU ---
            $viewSelectedIndex = if ($byConnection) { 1 } else { 0 }
            while ($true) {
                $typeIndicator = if (-not $byConnection) { "(*)" } else { "( )" }
                $connIndicator = if ($byConnection) { "(*)" } else { "( )" }
                $hiddenIndicator = if ($showHidden) { "[x]" } else { "[ ]" }
                
                $viewItems = [System.Collections.ArrayList]::new(@(
                    "$typeIndicator Devices by Type"
                    "$connIndicator Devices by Connection"
                    "$hiddenIndicator Show Hidden Devices"
                ))
                
                $res = Show-ListSelectionDialog "Choose a view option and press Enter:" "View Menu" $viewItems $viewSelectedIndex $width $height
                if ($null -eq $res) {
                    break
                }
                
                $viewSelectedIndex = $res
                if ($res -eq 0) {
                    $byConnection = $false
                    break # Apply and exit
                }
                elseif ($res -eq 1) {
                    $byConnection = $true
                    break # Apply and exit
                }
                elseif ($res -eq 2) {
                    $showHidden = -not $showHidden
                    # Keep dialog open to allow further selection or toggle!
                }
            }
            
            # Apply changes if we exited by choice (not escape)
            if ($null -ne $res) {
                $statusText = "Updating device tree view..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "" "" $width $height
                
                $rootNode = Get-DevicesAndTree $byConnection $showHidden
                $treeVisibleNodes = Get-VisibleNodes $rootNode
                $treeSelectedIndex = 0
                $treeScrollOffset = 0
                
                $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                $detailLines = Get-DeviceDetails $selectedNode.Device
                $detailsScrollOffset = 0
                
                $statusText = "View updated."
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'U') {
            # Update Driver
            $selectedDevice = $treeVisibleNodes[$treeSelectedIndex].Device
            if ($null -eq $selectedDevice) {
                $statusText = "Please select a device node first."
                $needsStatusRedraw = $true
                continue
            }
            
            $confirm = Show-InputBox "Type 'confirm' to confirm updating driver for this device:" "Confirm Update Driver" $width $height
            if ($confirm -eq 'confirm') {
                $infPath = Show-InputBox "Enter path to driver INF file (e.g. C:\Drivers\device.inf):" "Update Driver" $width $height
                if (-not [string]::IsNullOrEmpty($infPath)) {
                    $statusText = "Updating driver using pnputil..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "" "" $width $height
                    
                    try {
                        $out = pnputil /add-driver $infPath /install
                        $statusText = "PnPUtiL completed: " + $out[0]
                    } catch {
                        $statusText = "Error installing driver: " + $_.Exception.Message
                    }
                }
            } else {
                $statusText = "Update cancelled."
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'D') {
            # Disable Device
            $selectedDevice = $treeVisibleNodes[$treeSelectedIndex].Device
            if ($null -eq $selectedDevice) {
                $statusText = "Please select a device node first."
                $needsStatusRedraw = $true
                continue
            }
            
            $confirm = Show-InputBox "Type 'confirm' to confirm disabling this device:" "Confirm Disable Device" $width $height
            if ($confirm -eq 'confirm') {
                $statusText = "Disabling device: $($selectedDevice.FriendlyName)..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "" "" $width $height
                
                try {
                    Disable-PnpDevice -InstanceId $selectedDevice.InstanceId -Confirm:$false -ErrorAction Stop
                    $statusText = "Device disabled successfully."
                } catch {
                    # Fall back to pnputil
                    try {
                        pnputil /disable-device $selectedDevice.InstanceId | Out-Null
                        $statusText = "Device disabled (via pnputil)."
                    } catch {
                        $statusText = "Failed to disable: " + $_.Exception.Message
                    }
                }
                # Reload tree
                $rootNode = Get-DevicesAndTree $byConnection $showHidden
                $treeVisibleNodes = Get-VisibleNodes $rootNode
                $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                $detailLines = Get-DeviceDetails $selectedNode.Device
            } else {
                $statusText = "Disable cancelled."
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'E') {
            # Enable Device
            $selectedDevice = $treeVisibleNodes[$treeSelectedIndex].Device
            if ($null -eq $selectedDevice) {
                $statusText = "Please select a device node first."
                $needsStatusRedraw = $true
                continue
            }
            
            $confirm = Show-InputBox "Type 'confirm' to confirm enabling this device:" "Confirm Enable Device" $width $height
            if ($confirm -eq 'confirm') {
                $statusText = "Enabling device: $($selectedDevice.FriendlyName)..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "" "" $width $height
                
                try {
                    Enable-PnpDevice -InstanceId $selectedDevice.InstanceId -Confirm:$false -ErrorAction Stop
                    $statusText = "Device enabled successfully."
                } catch {
                    # Fall back to pnputil
                    try {
                        pnputil /enable-device $selectedDevice.InstanceId | Out-Null
                        $statusText = "Device enabled (via pnputil)."
                    } catch {
                        $statusText = "Failed to enable: " + $_.Exception.Message
                    }
                }
                # Reload tree
                $rootNode = Get-DevicesAndTree $byConnection $showHidden
                $treeVisibleNodes = Get-VisibleNodes $rootNode
                $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                $detailLines = Get-DeviceDetails $selectedNode.Device
            } else {
                $statusText = "Enable cancelled."
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'X') {
            # Uninstall Device
            $selectedDevice = $treeVisibleNodes[$treeSelectedIndex].Device
            if ($null -eq $selectedDevice) {
                $statusText = "Please select a device node first."
                $needsStatusRedraw = $true
                continue
            }
            
            $confirm = Show-InputBox "Type 'confirm' to confirm uninstalling this device:" "Confirm Uninstall Device" $width $height
            if ($confirm -eq 'confirm') {
                $statusText = "Uninstalling device..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "" "" $width $height
                
                try {
                    pnputil /remove-device $selectedDevice.InstanceId | Out-Null
                    $statusText = "Device uninstalled successfully."
                } catch {
                    $statusText = "Failed to uninstall: " + $_.Exception.Message
                }
                
                # Reload tree
                $rootNode = Get-DevicesAndTree $byConnection $showHidden
                $treeVisibleNodes = Get-VisibleNodes $rootNode
                $treeSelectedIndex = 0
                $treeScrollOffset = 0
                $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                $detailLines = Get-DeviceDetails $selectedNode.Device
            } else {
                $statusText = "Uninstall cancelled."
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'S') {
            # Scan for new hardware
            $statusText = "Scanning for hardware changes..."
            $needsStatusRedraw = $true
            Draw-Status $statusText "" "" $width $height
            
            try {
                pnputil /scan-devices | Out-Null
                $statusText = "Hardware scan completed successfully."
            } catch {
                $statusText = "Scan failed: " + $_.Exception.Message
            }
            
            # Reload tree
            $rootNode = Get-DevicesAndTree $byConnection $showHidden
            $treeVisibleNodes = Get-VisibleNodes $rootNode
            $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
            $detailLines = Get-DeviceDetails $selectedNode.Device
            
            $redrawAll = $true
            continue
        }
        
        if ($char -eq 'P' -or $key.Key -eq 'Enter') {
            $selectedDevice = $treeVisibleNodes[$treeSelectedIndex].Device
            if ($selectedDevice) {
                Show-DevicePropertiesDialog $selectedDevice $width $height
            } elseif ($key.Key -eq 'Enter') {
                # Toggle expansion of non-leaf category
                $node = $treeVisibleNodes[$treeSelectedIndex]
                if (-not $node.IsLeaf) {
                    $node.IsExpanded = -not $node.IsExpanded
                    $treeVisibleNodes = Get-VisibleNodes $rootNode
                    $needsTreeRedraw = $true
                }
            }
            $redrawAll = $true
            continue
        }
        
        # --- FOCUS NAVIGATION ---
        if ($global:focusArea -eq 0) {
            # Tree View
            $node = $treeVisibleNodes[$treeSelectedIndex]
            
            if ($key.Key -eq 'UpArrow') {
                if ($treeSelectedIndex -gt 0) {
                    $treeSelectedIndex--
                    if ($treeSelectedIndex -lt $treeScrollOffset) { $treeScrollOffset = $treeSelectedIndex }
                    $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                    $needsTreeRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($treeSelectedIndex -lt ($treeVisibleNodes.Count - 1)) {
                    $treeSelectedIndex++
                    $treeHeight = $height - 4
                    if ($treeSelectedIndex -ge ($treeScrollOffset + $treeHeight)) {
                        $treeScrollOffset = $treeSelectedIndex - $treeHeight + 1
                    }
                    $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                    $needsTreeRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $treeHeight = $height - 4
                $treeSelectedIndex = [Math]::Max(0, $treeSelectedIndex - $treeHeight)
                $treeScrollOffset = [Math]::Max(0, $treeScrollOffset - $treeHeight)
                if ($treeSelectedIndex -lt $treeScrollOffset) { $treeSelectedIndex = $treeScrollOffset }
                $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                $needsTreeRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $treeHeight = $height - 4
                $treeSelectedIndex = [Math]::Min($treeVisibleNodes.Count - 1, $treeSelectedIndex + $treeHeight)
                $treeScrollOffset = [Math]::Min($treeVisibleNodes.Count - $treeHeight, $treeScrollOffset + $treeHeight)
                if ($treeScrollOffset -lt 0) { $treeScrollOffset = 0 }
                if ($treeSelectedIndex -ge ($treeScrollOffset + $treeHeight)) {
                    $treeSelectedIndex = $treeScrollOffset + $treeHeight - 1
                }
                $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                $needsTreeRedraw = $true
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
                elseif ($null -ne $node.Parent -and $node.Parent.Id -ne 'ComputerRoot') {
                    $parentIndex = $treeVisibleNodes.IndexOf($node.Parent)
                    if ($parentIndex -ge 0) {
                        $treeSelectedIndex = $parentIndex
                        if ($treeSelectedIndex -lt $treeScrollOffset) { $treeScrollOffset = $treeSelectedIndex }
                        $selectedNode = $treeVisibleNodes[$treeSelectedIndex]
                        $needsTreeRedraw = $true
                    }
                }
            }
            elseif ($key.Key -eq 'Tab') {
                $global:focusArea = 1
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 1) {
            # Details View scrolling
            $detailHeight = $height - 4
            
            if ($key.Key -eq 'UpArrow') {
                if ($detailsScrollOffset -gt 0) {
                    $detailsScrollOffset--
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($detailsScrollOffset -lt ($detailLines.Count - $detailHeight)) {
                    $detailsScrollOffset++
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'Tab' -or $key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
            }
        }
    }
} finally {
    Restore-Console
}

