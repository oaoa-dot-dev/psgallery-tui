# PowerShell TUI Devices and Printers Main Driver
# Run this script to start the Devices and Printers console interface.
# Author: Antigravity

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

# --- PROMPT USER PROFILE SELECTION ---
function Select-UserProfile($width, $height) {
    $hkuSids = Get-ChildItem Registry::HKEY_USERS -ErrorAction SilentlyContinue | 
               Where-Object { $_.PSChildName -like 'S-1-5-21*' -and $_.PSChildName -notlike '*_Classes' } |
               Select-Object -ExpandProperty PSChildName
               
    $items = [System.Collections.ArrayList]::new()
    foreach ($sid in $hkuSids) {
        try {
            $user = [System.Security.Principal.SecurityIdentifier]::new($sid).Translate([System.Security.Principal.NTAccount]).Value
        } catch {
            $user = "Unknown User ($sid)"
        }
        $items.Add([PSCustomObject]@{ Label = $user; SID = $sid; Checked = $false }) | Out-Null
    }
    
    if ($items.Count -eq 0) {
        # Fallback if no active profiles are found or access denied
        $items.Add([PSCustomObject]@{ Label = "$([Environment]::UserDomainName)\$([Environment]::UserName) (Current)"; SID = "HKCU"; Checked = $true }) | Out-Null
    } else {
        $items[0].Checked = $true # Select first by default
    }
    
    $res = Show-CheckListDialog "Select User Profile to analyze (Choose ONE, Space to toggle):" "Select User Profile" $items $width $height
    if ($null -eq $res) { return $null }
    
    foreach ($item in $res) {
        if ($item.Checked) {
            return $item # Return the first checked user profile object
        }
    }
    return $items[0]
}

# --- DATA RETRIEVAL ---
function Get-DevicesAndPrinters($profile) {
    $sid = $profile.SID
    
    # 1. Fetch Printers from Registry
    $printers = [System.Collections.ArrayList]::new()
    
    $registryPath = if ($sid -eq "HKCU") {
        "Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows NT\CurrentVersion\Devices"
    } else {
        "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows NT\CurrentVersion\Devices"
    }
    
    $defaultPrinterName = ""
    $winRegPath = if ($sid -eq "HKCU") {
        "Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows NT\CurrentVersion\Windows"
    } else {
        "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows NT\CurrentVersion\Windows"
    }
    
    try {
        $defDevice = Get-ItemProperty $winRegPath -Name Device -ErrorAction SilentlyContinue
        if ($defDevice -and $defDevice.Device) {
            $defaultPrinterName = $defDevice.Device.Split(',')[0]
        }
    } catch {}
    
    # Get system-wide printer statuses (via native Get-Printer)
    $systemPrinters = @{}
    try {
        Get-Printer -ErrorAction SilentlyContinue | ForEach-Object {
            $systemPrinters[$_.Name] = $_.PrinterStatus.ToString()
        }
    } catch {}
    
    try {
        $regKeys = Get-ItemProperty $registryPath -ErrorAction SilentlyContinue
        if ($regKeys) {
            $props = $regKeys | Get-Member -MemberType NoteProperty
            $excludeProps = @('PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider', 'PSComputerName', 'RunspaceId')
            foreach ($prop in $props) {
                $pName = $prop.Name
                if ($excludeProps -contains $pName) { continue }
                $pValue = $regKeys.$pName
                
                $isDefault = ($pName -eq $defaultPrinterName)
                $status = if ($systemPrinters.ContainsKey($pName)) { $systemPrinters[$pName] } else { "Normal" }
                
                $printers.Add([PSCustomObject]@{
                    Name = $pName
                    PortOrDriver = $pValue
                    Status = $status
                    IsDefault = if ($isDefault) { "YES" } else { "NO" }
                    Type = "Printer"
                }) | Out-Null
            }
        }
    } catch {}
    
    # 2. Fetch User-Oriented Devices from PnpDevice
    $devices = Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object { $_.Present }
    
    $monitors = [System.Collections.ArrayList]::new()
    $audio = [System.Collections.ArrayList]::new()
    $inputs = [System.Collections.ArrayList]::new()
    $bluetooth = [System.Collections.ArrayList]::new()
    
    foreach ($dev in $devices) {
        $class = $dev.Class
        $mappedDev = [PSCustomObject]@{
            Name = if ($dev.FriendlyName) { $dev.FriendlyName } else { $dev.InstanceId }
            Class = $class
            Manufacturer = $dev.Manufacturer
            Status = $dev.Status
            Type = "Device"
            InstanceId = $dev.InstanceId
        }
        
        if ($class -eq "Monitor" -or $class -eq "Display") {
            $monitors.Add($mappedDev) | Out-Null
        }
        elseif ($class -eq "Media" -or $class -eq "AudioProcessingObject") {
            $audio.Add($mappedDev) | Out-Null
        }
        elseif ($class -eq "Keyboard" -or $class -eq "Mouse") {
            $inputs.Add($mappedDev) | Out-Null
        }
        elseif ($class -eq "Bluetooth") {
            $bluetooth.Add($mappedDev) | Out-Null
        }
    }
    # 3. Fetch Printer Ports
    $ports = [System.Collections.ArrayList]::new()
    try {
        Get-PrinterPort -ErrorAction SilentlyContinue | ForEach-Object {
            $ports.Add([PSCustomObject]@{
                Name = $_.Name
                Description = $_.Description
                PortMonitor = $_.PortMonitor
                Type = "Port"
            }) | Out-Null
        }
    } catch {}
    
    # Pack everything
    return @{
        Printers = $printers
        Monitors = $monitors
        Audio = $audio
        Inputs = $inputs
        Bluetooth = $bluetooth
        Ports = $ports
    }
}

# --- CATEGORIES TREE ---
$categoriesTree = @(
    [PSCustomObject]@{ Id = "Printers"; Label = "Printers"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Ports"; Label = "Printer Ports"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Monitors"; Label = "Displays & Monitors"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Audio"; Label = "Audio & Multimedia"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Inputs"; Label = "Input Devices (KB/Mouse)"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Bluetooth"; Label = "Bluetooth Devices"; Level = 0; IsLeaf = $true }
)

$printerCols = @(
    @{ Label = "Printer Name"; Prop = "Name"; Align = "Left"; Width = 25 }
    @{ Label = "Port / Driver Value"; Prop = "PortOrDriver"; Align = "Left"; Width = 30 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }
    @{ Label = "Default"; Prop = "IsDefault"; Align = "Center"; Width = 8 }
)

$portCols = @(
    @{ Label = "Port Name"; Prop = "Name"; Align = "Left"; Width = 25 }
    @{ Label = "Description"; Prop = "Description"; Align = "Left"; Width = 25 }
    @{ Label = "Port Monitor"; Prop = "PortMonitor"; Align = "Left"; Width = 25 }
)

$deviceCols = @(
    @{ Label = "Device Name"; Prop = "Name"; Align = "Left"; Width = 30 }
    @{ Label = "Class"; Prop = "Class"; Align = "Left"; Width = 12 }
    @{ Label = "Manufacturer"; Prop = "Manufacturer"; Align = "Left"; Width = 20 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 10 }
)

# --- STARTUP DIALOGS ---
$width = [Console]::WindowWidth
$height = [Console]::WindowHeight

Initialize-Console
[Console]::Write("$ESC[2J")

# Prompt user selection
$selectedProfile = Select-UserProfile $width $height
if ($null -eq $selectedProfile) {
    Restore-Console
    Write-Host "No user profile selected. Exiting."
    exit
}

# Load profile data
$data = Get-DevicesAndPrinters $selectedProfile
$selectedCategoryIndex = 0
Update-LayoutDimensions $width $height
$global:mainHeight = 12 # Override mainHeight to keep table at ~10 rows, maximizing details pane

$tableSelectedIndex = 0
$tableScrollOffset = 0
$detailsScrollOffset = 0

$global:focusArea = 0 # 0: Categories, 1: Table, 2: Details

$redrawAll = $true
$needsTreeRedraw = $true
$needsTableRedraw = $true
$needsDetailsRedraw = $true
$needsStatusRedraw = $true

$statusText = "Analyzing profile: $($selectedProfile.Label). Use Arrows and Tab to navigate."

try {
    while ($true) {
        $activeCategory = $categoriesTree[$selectedCategoryIndex]
        $activeItems = switch ($activeCategory.Id) {
            "Printers" { $data.Printers }
            "Ports"    { $data.Ports }
            "Monitors" { $data.Monitors }
            "Audio"    { $data.Audio }
            "Inputs"   { $data.Inputs }
            "Bluetooth"{ $data.Bluetooth }
        }
        
        $activeCols = if ($activeCategory.Id -eq "Printers") {
            $printerCols
        } elseif ($activeCategory.Id -eq "Ports") {
            $portCols
        } else {
            $deviceCols
        }
        
        # 1. Resize Check
        $newWidth = [Console]::WindowWidth
        $newHeight = [Console]::WindowHeight
        if ($newWidth -ne $width -or $newHeight -ne $height) {
            $width = $newWidth
            $height = $newHeight
            Update-LayoutDimensions $width $height
            $global:mainHeight = 12
            [Console]::Write("$ESC[2J")
            $redrawAll = $true
        }
        
        # 2. Redraw Components
        if ($redrawAll) {
            $rightWidth = $width - $global:leftWidth - 4
            Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "CATEGORIES" "ITEMS IN CATEGORY" "PROPERTIES"
            
            $menuItems = if ($activeCategory.Id -eq "Printers") {
                @("Shift+D: Set Default", "Shift+A: Add Printer", "Shift+X: Delete Printer", "Shift+U: Change User", "Shift+R: Refresh", "Ctrl+Q: Exit")
            } elseif ($activeCategory.Id -eq "Ports") {
                @("Shift+A: Add Port", "Shift+X: Delete Port", "Shift+U: Change User", "Shift+R: Refresh", "Ctrl+Q: Exit")
            } else {
                @("Shift+U: Change User", "Ctrl+Q: Exit", "Shift+Q: Exit")
            }
            Draw-Menu $width $menuItems
            
            $needsTreeRedraw = $true
            $needsTableRedraw = $true
            $needsDetailsRedraw = $true
            $needsStatusRedraw = $true
            $redrawAll = $false
        }
        
        if ($needsTreeRedraw) {
            Draw-TreeView ([System.Collections.ArrayList]::new($categoriesTree)) $selectedCategoryIndex 0 $global:leftWidth ($height - 4) ($global:focusArea -eq 0)
            $needsTreeRedraw = $false
        }
        
        if ($needsTableRedraw) {
            $rightWidth = $width - $global:leftWidth - 4
            
            if ($activeCategory.Id -eq "Printers") {
                # Printers: dynamically size Name (40%) and PortOrDriver (60%)
                $fixedW = 0
                foreach ($col in $activeCols) {
                    if ($col.Prop -ne 'Name' -and $col.Prop -ne 'PortOrDriver') {
                        $fixedW += $col.Width + 1
                    }
                }
                $remainingW = $rightWidth - $fixedW - 2
                if ($remainingW -lt 20) { $remainingW = 20 }
                
                $nameCol = $activeCols | Where-Object { $_.Prop -eq 'Name' }
                $portCol = $activeCols | Where-Object { $_.Prop -eq 'PortOrDriver' }
                if ($nameCol -and $portCol) {
                    $nameCol.Width = [int]($remainingW * 0.40)
                    if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
                    $portCol.Width = $remainingW - $nameCol.Width
                    if ($portCol.Width -lt 10) { $portCol.Width = 10 }
                }
            } else {
                # Devices: dynamically size Name to fill remainder
                $totalW = 0
                foreach ($col in $activeCols) {
                    if ($col.Prop -ne 'Name') { $totalW += $col.Width + 1 }
                }
                $nameCol = $activeCols | Where-Object { $_.Prop -eq 'Name' }
                if ($nameCol) {
                    $nameCol.Width = $rightWidth - $totalW - 1
                    if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
                }
            }
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $activeCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $activeCols ($global:leftWidth + 2) 3 $rightWidth ($global:mainHeight - 2) ($global:focusArea -eq 1)
            $needsTableRedraw = $false
        }
        
        if ($needsDetailsRedraw) {
            $rightWidth = $width - $global:leftWidth - 4
            $selectedItem = if ($activeItems.Count -gt 0 -and $tableSelectedIndex -lt $activeItems.Count) {
                $activeItems[$tableSelectedIndex]
            } else { $null }
            
            $itemDetails = [System.Collections.ArrayList]::new()
            if ($null -ne $selectedItem) {
                if ($selectedItem.Type -eq "Printer") {
                    $itemDetails.Add("PRINTER PROPERTIES") | Out-Null
                    $itemDetails.Add("-" * 18) | Out-Null
                    $itemDetails.Add("Printer Name:  $($selectedItem.Name)") | Out-Null
                    $itemDetails.Add("Port/Driver:   $($selectedItem.PortOrDriver)") | Out-Null
                    $itemDetails.Add("Status:        $($selectedItem.Status)") | Out-Null
                    $itemDetails.Add("Is Default:    $($selectedItem.IsDefault)") | Out-Null
                    $itemDetails.Add("Profile SID:   $($selectedProfile.SID)") | Out-Null
                } elseif ($selectedItem.Type -eq "Port") {
                    $itemDetails.Add("PRINTER PORT PROPERTIES") | Out-Null
                    $itemDetails.Add("-" * 23) | Out-Null
                    $itemDetails.Add("Port Name:     $($selectedItem.Name)") | Out-Null
                    $itemDetails.Add("Description:   $($selectedItem.Description)") | Out-Null
                    $itemDetails.Add("Port Monitor:  $($selectedItem.PortMonitor)") | Out-Null
                } else {
                    $itemDetails.Add("DEVICE PROPERTIES") | Out-Null
                    $itemDetails.Add("-" * 18) | Out-Null
                    $itemDetails.Add("Device Name:   $($selectedItem.Name)") | Out-Null
                    $itemDetails.Add("Class:         $($selectedItem.Class)") | Out-Null
                    $itemDetails.Add("Manufacturer:  $($selectedItem.Manufacturer)") | Out-Null
                    $itemDetails.Add("Status:        $($selectedItem.Status)") | Out-Null
                    $itemDetails.Add("Instance ID:   $($selectedItem.InstanceId)") | Out-Null
                }
            } else {
                $itemDetails.Add("No item selected.") | Out-Null
            }
            
            $detailHeight = $height - $global:mainHeight - 4
            Draw-Details $null $itemDetails $detailsScrollOffset ($global:leftWidth + 2) ($global:mainHeight + 2) $rightWidth $detailHeight
            $needsDetailsRedraw = $false
        }
        
        if ($needsStatusRedraw) {
            $focusTxt = switch ($global:focusArea) {
                0 { "Categories" }
                1 { "Table" }
                2 { "Details" }
            }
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
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if (($isCtrl -or $isShift) -and $key.Key -eq 'Q') {
            break
        }
        
        # Printer manipulation commands
        if ($isShift -and $key.Key -eq 'D' -and $activeCategory.Id -eq "Printers") {
            # Set default printer
            $selectedPrinter = if ($data.Printers.Count -gt 0) { $data.Printers[$tableSelectedIndex] } else { $null }
            if ($selectedPrinter) {
                $statusText = "Setting default printer to $($selectedPrinter.Name)..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "" "" $width $height
                
                $sid = $selectedProfile.SID
                $winRegPath = if ($sid -eq "HKCU") {
                    "Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows NT\CurrentVersion\Windows"
                } else {
                    "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows NT\CurrentVersion\Windows"
                }
                
                try {
                    # Format standard device string: PrinterName,winspool,Port
                    $port = $selectedPrinter.PortOrDriver.Split(',')[1]
                    if (-not $port) { $port = "Ne00:" }
                    $deviceValue = "$($selectedPrinter.Name),winspool,$port"
                    Set-ItemProperty -Path $winRegPath -Name Device -Value $deviceValue -ErrorAction Stop
                    $statusText = "Default printer changed successfully."
                } catch {
                    $statusText = "Failed to change default printer: " + $_.Exception.Message
                }
                
                # Reload
                $data = Get-DevicesAndPrinters $selectedProfile
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'A' -and $activeCategory.Id -eq "Printers") {
            # Add Printer connection
            $pName = Show-InputBox "Enter Printer Name to add:" "Add Printer" $width $height
            if (-not [string]::IsNullOrEmpty($pName)) {
                $pPort = Show-InputBox "Enter Port / Driver value (e.g. winspool,Ne00:):" "Add Printer" $width $height
                if ([string]::IsNullOrEmpty($pPort)) { $pPort = "winspool,Ne00:" }
                
                $statusText = "Adding printer registry key..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "" "" $width $height
                
                $sid = $selectedProfile.SID
                $registryPath = if ($sid -eq "HKCU") {
                    "Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows NT\CurrentVersion\Devices"
                } else {
                    "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows NT\CurrentVersion\Devices"
                }
                
                try {
                    Set-ItemProperty -Path $registryPath -Name $pName -Value $pPort -ErrorAction Stop
                    $statusText = "Printer connection added successfully."
                } catch {
                    $statusText = "Failed to add printer: " + $_.Exception.Message
                }
                
                # Reload
                $data = Get-DevicesAndPrinters $selectedProfile
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'X' -and $activeCategory.Id -eq "Printers") {
            # Delete Printer connection
            $selectedPrinter = if ($data.Printers.Count -gt 0) { $data.Printers[$tableSelectedIndex] } else { $null }
            if ($selectedPrinter) {
                $confirm = Show-InputBox "Type 'confirm' to confirm deleting printer $($selectedPrinter.Name):" "Confirm Delete Printer" $width $height
                if ($confirm -eq 'confirm') {
                    $statusText = "Deleting printer registry key..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "" "" $width $height
                    
                    $sid = $selectedProfile.SID
                    $registryPath = if ($sid -eq "HKCU") {
                        "Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows NT\CurrentVersion\Devices"
                    } else {
                        "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows NT\CurrentVersion\Devices"
                    }
                    
                    try {
                        Remove-ItemProperty -Path $registryPath -Name $selectedPrinter.Name -ErrorAction Stop
                        $statusText = "Printer connection removed."
                    } catch {
                        $statusText = "Failed to delete printer: " + $_.Exception.Message
                    }
                    
                    # Reload
                    $data = Get-DevicesAndPrinters $selectedProfile
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                } else {
                    $statusText = "Delete cancelled."
                }
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'A' -and $activeCategory.Id -eq "Ports") {
            # Add Printer Port
            $portName = Show-InputBox "Enter Port Name (e.g. IP_192.168.1.100 or LPT2:):" "Add Printer Port" $width $height
            if (-not [string]::IsNullOrEmpty($portName)) {
                $portTypes = [System.Collections.ArrayList]::new(@("Standard TCP/IP Port", "Local Port"))
                $typeIdx = Show-ListSelectionDialog "Select Port Type:" "Port Type" $portTypes 0 $width $height
                
                if ($null -ne $typeIdx) {
                    $statusText = "Adding printer port..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "" "" $width $height
                    
                    try {
                        if ($typeIdx -eq 0) {
                            # TCP/IP Port
                            $hostAddress = $portName -replace '^IP_', ''
                            $ipPrompt = Show-InputBox "Enter Printer Host Address (default: $hostAddress):" "TCP/IP Address" $width $height
                            if (-not [string]::IsNullOrEmpty($ipPrompt)) {
                                $hostAddress = $ipPrompt
                            }
                            Add-PrinterPort -Name $portName -PrinterHostAddress $hostAddress -ErrorAction Stop
                        } else {
                            # Local Port
                            Add-PrinterPort -Name $portName -ErrorAction Stop
                        }
                        $statusText = "Printer port '$portName' added successfully."
                    } catch {
                        $statusText = "Failed to add port: " + $_.Exception.Message
                    }
                    
                    # Reload
                    $data = Get-DevicesAndPrinters $selectedProfile
                }
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'X' -and $activeCategory.Id -eq "Ports") {
            # Delete Printer Port
            $selectedPort = if ($data.Ports.Count -gt 0) { $data.Ports[$tableSelectedIndex] } else { $null }
            if ($selectedPort) {
                $confirm = Show-InputBox "Type 'confirm' to confirm deleting port $($selectedPort.Name):" "Confirm Delete Port" $width $height
                if ($confirm -eq 'confirm') {
                    $statusText = "Deleting printer port $($selectedPort.Name)..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "" "" $width $height
                    
                    try {
                        Remove-PrinterPort -Name $selectedPort.Name -ErrorAction Stop
                        $statusText = "Printer port removed successfully."
                    } catch {
                        $statusText = "Failed to delete port: " + $_.Exception.Message
                    }
                    
                    # Reload
                    $data = Get-DevicesAndPrinters $selectedProfile
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                } else {
                    $statusText = "Delete cancelled."
                }
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'U') {
            # Change user profile
            $newProfile = Select-UserProfile $width $height
            if ($null -ne $newProfile) {
                $selectedProfile = $newProfile
                $statusText = "Loading new profile: $($selectedProfile.Label)..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "" "" $width $height
                
                $data = Get-DevicesAndPrinters $selectedProfile
                $selectedCategoryIndex = 0
                $tableSelectedIndex = 0
                $tableScrollOffset = 0
                $detailsScrollOffset = 0
                $statusText = "Loaded profile: $($selectedProfile.Label)."
            }
            $redrawAll = $true
            continue
        }
        
        if ($isShift -and $key.Key -eq 'R') {
            # Refresh
            $statusText = "Refreshing data..."
            $needsStatusRedraw = $true
            Draw-Status $statusText "" "" $width $height
            $data = Get-DevicesAndPrinters $selectedProfile
            $statusText = "Data refreshed."
            $redrawAll = $true
            continue
        }
        
        # --- FOCUS NAVIGATION ---
        if ($global:focusArea -eq 0) {
            # Categories Tree
            if ($key.Key -eq 'UpArrow') {
                if ($selectedCategoryIndex -gt 0) {
                    $selectedCategoryIndex--
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $detailsScrollOffset = 0
                    $needsTreeRedraw = $true
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($selectedCategoryIndex -lt ($categoriesTree.Count - 1)) {
                    $selectedCategoryIndex++
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $detailsScrollOffset = 0
                    $needsTreeRedraw = $true
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                if ($activeItems.Count -gt 0) {
                    $global:focusArea = 1
                } else {
                    $global:focusArea = 2
                }
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 1) {
            # Items Table
            $tableHeight = $global:mainHeight - 2
            
            if ($key.Key -eq 'UpArrow') {
                if ($tableSelectedIndex -gt 0) {
                    $tableSelectedIndex--
                    if ($tableSelectedIndex -lt $tableScrollOffset) { $tableScrollOffset = $tableSelectedIndex }
                    $detailsScrollOffset = 0
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($tableSelectedIndex -lt ($activeItems.Count - 1)) {
                    $tableSelectedIndex++
                    if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                        $tableScrollOffset = $tableSelectedIndex - $tableHeight + 1
                    }
                    $detailsScrollOffset = 0
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $tableSelectedIndex = [Math]::Max(0, $tableSelectedIndex - $tableHeight)
                $tableScrollOffset = [Math]::Max(0, $tableScrollOffset - $tableHeight)
                if ($tableSelectedIndex -lt $tableScrollOffset) { $tableSelectedIndex = $tableScrollOffset }
                $detailsScrollOffset = 0
                $needsTableRedraw = $true
                $needsDetailsRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $tableSelectedIndex = [Math]::Min($activeItems.Count - 1, $tableSelectedIndex + $tableHeight)
                $tableScrollOffset = [Math]::Min($activeItems.Count - $tableHeight, $tableScrollOffset + $tableHeight)
                if ($tableScrollOffset -lt 0) { $tableScrollOffset = 0 }
                if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                    $tableSelectedIndex = $tableScrollOffset + $tableHeight - 1
                }
                $detailsScrollOffset = 0
                $needsTableRedraw = $true
                $needsDetailsRedraw = $true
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
            # Details View scrolling
            $detailHeight = $height - $global:mainHeight - 4
            
            # Estimate detail lines count
            $detailsCount = if ($activeCategory.Id -eq "Printers") { 8 } else { 8 }
            
            if ($key.Key -eq 'UpArrow') {
                if ($detailsScrollOffset -gt 0) {
                    $detailsScrollOffset--
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($detailsScrollOffset -lt ($detailsCount - $detailHeight)) {
                    $detailsScrollOffset++
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                $global:focusArea = if ($isShift) { if ($activeItems.Count -gt 0) { 1 } else { 0 } } else { 0 }
                $redrawAll = $true
            }
            elseif ($key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
            }
        }
    }
} finally {
    Restore-Console
}

