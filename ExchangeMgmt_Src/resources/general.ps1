function Show-ResourceDetailsPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["DisplayName"] = if ($Resource.DisplayName) { $Resource.DisplayName } else { "" }
    $originalValues["PrimarySmtpAddress"] = if ($Resource.PrimarySmtpAddress) { $Resource.PrimarySmtpAddress } else { "" }
    $originalValues["Capacity"] = if ($null -ne $Resource.Capacity) { $Resource.Capacity.ToString() } else { "0" }
    $originalValues["Department"] = if ($Resource.Department) { $Resource.Department } else { "" }
    $originalValues["Company"] = if ($Resource.Company) { $Resource.Company } else { "" }
    $originalValues["AddressBookPolicy"] = if ($Resource.AddressBookPolicy) { $Resource.AddressBookPolicy } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "DisplayName"; Label = "Room name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "PrimarySmtpAddress"; Label = "Resource email"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Capacity"; Label = "Capacity"; ReadOnly = ($Resource.ResourceType -ne "Room") }
        @{ Type = "Field"; Key = "Department"; Label = "Department"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Company"; Label = "Company"; ReadOnly = $false }
        @{ Type = "Field"; Key = "AddressBookPolicy"; Label = "Address book policy"; ReadOnly = $true }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Resource Details "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit/Select │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit/Select │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $name = $currentValues["DisplayName"]
                $email = $currentValues["PrimarySmtpAddress"]
                $capacityStr = $currentValues["Capacity"]
                $capacity = 0
                [int]::TryParse($capacityStr, [ref]$capacity) | Out-Null
                $dept = $currentValues["Department"]
                $company = $currentValues["Company"]
                $abp = $currentValues["AddressBookPolicy"]
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -DisplayName '$name' -PrimarySmtpAddress '$email' -ResourceCapacity $capacity -Department '$dept' -Company '$company' -AddressBookPolicy '$abp' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -DisplayName $name -PrimarySmtpAddress $email -ResourceCapacity $capacity -Department $dept -Company $company -AddressBookPolicy $abp -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.DisplayName = $name
                $Resource.PrimarySmtpAddress = $email
                $Resource.Capacity = $capacity
                $Resource.Department = $dept
                $Resource.Company = $company
                $Resource.AddressBookPolicy = $abp
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($focusedItem.Key -eq "AddressBookPolicy") {
                # ABP dropdown selection
                $abpList = [System.Collections.ArrayList]::new()
                if (Get-Command Get-AddressBookPolicy -ErrorAction SilentlyContinue) {
                    try {
                        $abps = Get-AddressBookPolicy -ResultSize 1000 -ErrorAction SilentlyContinue
                        foreach ($a in $abps) { $abpList.Add($a.Name) | Out-Null }
                    } catch {}
                }
                if ($abpList.Count -eq 0) {
                    $abpList.AddRange(@("Default Address Book Policy", "ABP-HQ", "ABP-Branch", "ABP-Remote"))
                }
                
                $selectedAbp = Show-SearchableListDialog "Select Address Book Policy" $abpList $currentValues["AddressBookPolicy"] $Width $Height
                if ($null -ne $selectedAbp) {
                    $currentValues["AddressBookPolicy"] = $selectedAbp
                }
                $redrawAll = $true
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if (-not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if (-not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceAdditionalInfoPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["IsWheelChairAccessible"] = $Resource.IsWheelChairAccessible
    $originalValues["Tags"] = if ($Resource.Tags) { $Resource.Tags } else { "" }
    $originalValues["AudioDeviceName"] = if ($Resource.AudioDeviceName) { $Resource.AudioDeviceName } else { "" }
    $originalValues["DisplayDeviceName"] = if ($Resource.DisplayDeviceName) { $Resource.DisplayDeviceName } else { "" }
    $originalValues["VideoDeviceName"] = if ($Resource.VideoDeviceName) { $Resource.VideoDeviceName } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "IsWheelChairAccessible"; Label = "Wheelchair accessible" }
        @{ Type = "Field"; Key = "Tags"; Label = "Tags (comma-separated)" }
        @{ Type = "Field"; Key = "AudioDeviceName"; Label = "Audio device name" }
        @{ Type = "Field"; Key = "DisplayDeviceName"; Label = "Display device name" }
        @{ Type = "Field"; Key = "VideoDeviceName"; Label = "Video device name" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Additional Info "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                if ($item.Type -eq "Toggle") {
                    $dispVal = if ($val) { "[X] Yes" } else { "[ ] No" }
                    Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
                } else {
                    $dispVal = $val
                    if ($dispVal.Length -gt ($inputWidth - 2)) {
                        $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                    }
                    Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
                }
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field") {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $wheelchair = $currentValues["IsWheelChairAccessible"]
                $tags = $currentValues["Tags"]
                $audio = $currentValues["AudioDeviceName"]
                $display = $currentValues["DisplayDeviceName"]
                $video = $currentValues["VideoDeviceName"]
                $tagsArray = $tags -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
                
                $cmdStr = "Set-Place -Identity '$($Resource.PrimarySmtpAddress)' -IsWheelChairAccessible `$($wheelchair) -Tags @(" + (($tagsArray | ForEach-Object { "'$_'" }) -join ", ") + ") -AudioDeviceName '$audio' -DisplayDeviceName '$display' -VideoDeviceName '$video'"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Place..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Place -ErrorAction SilentlyContinue) {
                        Set-Place -Identity $Resource.PrimarySmtpAddress -IsWheelChairAccessible $wheelchair -Tags $tagsArray -AudioDeviceName $audio -DisplayDeviceName $display -VideoDeviceName $video
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.IsWheelChairAccessible = $wheelchair
                $Resource.Tags = $tags
                $Resource.AudioDeviceName = $audio
                $Resource.DisplayDeviceName = $display
                $Resource.VideoDeviceName = $video
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceContactInfoPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["Office"] = if ($Resource.Office) { $Resource.Office } else { "" }
    $originalValues["Phone"] = if ($Resource.Phone) { $Resource.Phone } else { "" }
    $originalValues["StreetAddress"] = if ($Resource.StreetAddress) { $Resource.StreetAddress } else { "" }
    $originalValues["City"] = if ($Resource.City) { $Resource.City } else { "" }
    $originalValues["StateOrProvince"] = if ($Resource.StateOrProvince) { $Resource.StateOrProvince } else { "" }
    $originalValues["PostalCode"] = if ($Resource.PostalCode) { $Resource.PostalCode } else { "" }
    $originalValues["CountryOrRegion"] = if ($Resource.CountryOrRegion) { $Resource.CountryOrRegion } else { "" }
    $originalValues["Notes"] = if ($Resource.Notes) { $Resource.Notes } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "Office"; Label = "Location/Office" }
        @{ Type = "Field"; Key = "Phone"; Label = "Phone number" }
        @{ Type = "Field"; Key = "StreetAddress"; Label = "Street address" }
        @{ Type = "Field"; Key = "City"; Label = "City" }
        @{ Type = "Field"; Key = "StateOrProvince"; Label = "State or province" }
        @{ Type = "Field"; Key = "PostalCode"; Label = "Zip or postal code" }
        @{ Type = "Field"; Key = "CountryOrRegion"; Label = "Country or region" }
        @{ Type = "Field"; Key = "Notes"; Label = "Notes" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Contact Info "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Arrows/Tab] Navigate │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Arrows/Tab] Navigate │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $currVal = $currentValues[$focusedItem.Key]
        $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
        $cursorX = $startX + $labelWidth + 1 + $valDispLen
        $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $office = $currentValues["Office"]
                $phone = $currentValues["Phone"]
                $street = $currentValues["StreetAddress"]
                $city = $currentValues["City"]
                $state = $currentValues["StateOrProvince"]
                $zip = $currentValues["PostalCode"]
                $country = $currentValues["CountryOrRegion"]
                $notes = $currentValues["Notes"]
                
                $cmdStr = "Set-User -Identity '$($Resource.PrimarySmtpAddress)' -Office '$office' -Phone '$phone' -StreetAddress '$street' -City '$city' -StateOrProvince '$state' -PostalCode '$zip' -CountryOrRegion '$country' -Notes '$notes' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-User..." $spinChars[0]
                
                try {
                    if (Get-Command Set-User -ErrorAction SilentlyContinue) {
                        Set-User -Identity $Resource.PrimarySmtpAddress -Office $office -Phone $phone -StreetAddress $street -City $city -StateOrProvince $state -PostalCode $zip -CountryOrRegion $country -Notes $notes -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.Office = $office
                $Resource.Phone = $phone
                $Resource.StreetAddress = $street
                $Resource.City = $city
                $Resource.StateOrProvince = $state
                $Resource.PostalCode = $zip
                $Resource.CountryOrRegion = $country
                $Resource.Notes = $notes
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceGalVisibilityPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["HiddenFromAddressListsEnabled"] = $Resource.HiddenFromAddressListsEnabled
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "HiddenFromAddressListsEnabled"; Label = "Hide from global address list" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = ($currentValues["HiddenFromAddressListsEnabled"] -ne $originalValues["HiddenFromAddressListsEnabled"])
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit GAL Visibility "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 32
        $inputWidth = $sbWidth - $labelWidth - 6
        
        $item = $formItems[0]
        $isFocused = ($focusedItemIndex -eq 0)
        
        $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
        $val = $currentValues[$item.Key]
        $dispVal = if ($val) { "[X] Hidden" } else { "[ ] Visible" }
        
        $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
        $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
        
        Write-At $startX 2 $lbl $lblColor
        Write-At ($startX + $labelWidth) 2 $dispVal.PadRight($inputWidth) $boxColor
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $hidden = $currentValues["HiddenFromAddressListsEnabled"]
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -HiddenFromAddressListsEnabled `$($hidden) -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -HiddenFromAddressListsEnabled $hidden -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.HiddenFromAddressListsEnabled = $hidden
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            $currentValues["HiddenFromAddressListsEnabled"] = -not $currentValues["HiddenFromAddressListsEnabled"]
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceMailTipPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalVal = if ($null -ne $Resource.MailTip) { $Resource.MailTip.ToString() } else { "" }
    $currentVal = $originalVal
    
    $redrawAll = $true
    
    $labelWidth = 24
    $inputWidth = $sbWidth - $labelWidth - 6
    
    while ($true) {
        $isDirty = ($currentVal.Trim() -ne $originalVal.Trim())
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit MailTip "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "A MailTip is a custom informational message displayed to senders when they compose an email to this resource in Outlook or OWA."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $redrawAll = $false
        }
        
        $inputY = $Height - 6
        Write-At ($sbX + 3) $inputY (" " * ($sbWidth - 6))
        Write-At ($sbX + 3) $inputY "MailTip Text:".PadRight($labelWidth) 'Cyan'
        
        $dispVal = $currentVal
        if ($dispVal.Length -gt ($inputWidth - 2)) {
            $dispVal = $dispVal.Substring(0, $inputWidth - 2)
        }
        $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
        Write-At ($sbX + 3 + $labelWidth) $inputY $fieldVal 'SelectedActive'
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $valDispLen = [Math]::Min($currentVal.Length, $inputWidth - 2)
        Set-Cursor ($sbX + 3 + $labelWidth + 1 + $valDispLen) $inputY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $tipVal = $currentVal.Trim()
                $cmdTip = if ($tipVal -eq "Off" -or $tipVal -eq "") { "`$null" } else { "'$tipVal'" }
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -MailTip $cmdTip -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        $pTip = if ($tipVal -eq "Off" -or $tipVal -eq "") { $null } else { $tipVal }
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -MailTip $pTip -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.MailTip = if ($tipVal -eq "") { "" } else { $tipVal }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard changes") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($currentVal.Length -gt 0) {
                $currentVal = $currentVal.Substring(0, $currentVal.Length - 1)
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentVal.Length -lt ($inputWidth - 2)) {
                    $currentVal += $key.KeyChar
                }
            }
        }
    }
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceEmailAddressesPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalAddresses = [System.Collections.ArrayList]::new()
    if ($Resource.EmailAddresses) {
        foreach ($addr in $Resource.EmailAddresses) {
            $prefix = ""
            $val = ""
            if ($addr -like "*:*") {
                $parts = $addr -split ':', 2
                $prefix = $parts[0]
                $val = $parts[1]
            } else {
                $prefix = "smtp"
                $val = $addr
            }
            $originalAddresses.Add([PSCustomObject]@{
                Prefix = $prefix
                Address = $val
                IsPrimary = ($prefix -eq "SMTP")
            }) | Out-Null
        }
    }
    
    $emailList = [System.Collections.ArrayList]::new()
    foreach ($item in $originalAddresses) {
        $emailList.Add([PSCustomObject]@{
            Prefix = $item.Prefix
            Address = $item.Address
            IsPrimary = $item.IsPrimary
        }) | Out-Null
    }
    
    $selectedIndex = 0
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        if ($emailList.Count -ne $originalAddresses.Count) {
            $isDirty = $true
        } else {
            for ($k = 0; $k -lt $emailList.Count; $k++) {
                $c = $emailList[$k]
                $o = $originalAddresses[$k]
                if ($c.Prefix -ne $o.Prefix -or $c.Address -ne $o.Address -or $c.IsPrimary -ne $o.IsPrimary) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Manage email address types "
            $titleX = $sbX + [int]((($sbWidth - $titleText.Length) / 2))
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Each email address type has one default reply address. The default reply address is displayed in bold."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            
            $redrawAll = $false
        }
        
        $tableStartY = 6
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        $addButtonFocused = ($selectedIndex -eq 0)
        $addBtnCol = if ($addButtonFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($sbX + 4) $tableStartY " ✚ Add email address type " $addBtnCol
        
        for ($i = 0; $i -lt $emailList.Count; $i++) {
            $item = $emailList[$i]
            $y = $tableStartY + 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            $rowFocused = ($selectedIndex -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            
            $prefixStr = $item.Prefix.PadRight(6).Substring(0, 6)
            $isPrimarySmtp = ($item.Prefix -eq "SMTP")
            
            $addrText = $item.Address
            $maxAddrLen = $sbWidth - 25
            if ($addrText.Length -gt $maxAddrLen) { $addrText = $addrText.Substring(0, $maxAddrLen - 3) + "..." }
            
            $dispText = "$prefixStr  $addrText"
            if ($isPrimarySmtp) {
                $dispText += " (Primary)"
            }
            
            Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Select/Edit │ [Del] Delete │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Select/Edit │ [Del] Delete"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $addressesArray = @()
                $newPrimaryEmail = ""
                
                foreach ($item in $emailList) {
                    $formattedAddr = "$($item.Prefix):$($item.Address)"
                    $addressesArray += $formattedAddr
                    if ($item.Prefix -eq "SMTP") {
                        $newPrimaryEmail = $item.Address
                    }
                }
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -EmailAddresses @(" + (($addressesArray | ForEach-Object { "'$_'" }) -join ", ") + ")"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -EmailAddresses $addressesArray -Confirm:$false
                        $global:powershellLogs.Add("Success: Set-Mailbox (Emails) succeeded.") | Out-Null
                    } else {
                        Start-Sleep -Seconds 1
                        $global:powershellLogs.Add("Simulation Mode: Set-Mailbox (Emails) successfully completed.") | Out-Null
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.EmailAddresses = [System.Collections.ArrayList]::new(($addressesArray))
                if ($newPrimaryEmail) {
                    $Resource.PrimarySmtpAddress = $newPrimaryEmail
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt $emailList.Count) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($selectedIndex -gt 0) {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                if ($targetAddr.Prefix -eq "SMTP") {
                    Show-ListSelectionDialog "Cannot delete the primary SMTP address." "Error" ([System.Collections.ArrayList]@("OK")) 0 $Width $Height | Out-Null
                    $redrawAll = $true
                } else {
                    $emailList.RemoveAt($targetIndex)
                    if ($selectedIndex -gt $emailList.Count) { $selectedIndex = $emailList.Count }
                }
            }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($selectedIndex -eq 0) {
                $newAddr = Show-AddEditEmailAddressDialog "New email address" $null $Width $Height
                if ($null -ne $newAddr) {
                    if ($newAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList.Add($newAddr) | Out-Null
                }
                $redrawAll = $true
            } else {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                
                $editedAddr = Show-AddEditEmailAddressDialog "Edit email address" $targetAddr $Width $Height
                if ($null -ne $editedAddr) {
                    if ($editedAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList[$targetIndex] = $editedAddr
                }
                $redrawAll = $true
            }
        }
    }
}

function Show-ResourceCustomAttributesPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $fields = @()
    for ($idx = 1; $idx -le 15; $idx++) { $fields += "CustomAttribute$idx" }
    
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Resource.$f) { $Resource.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @()
    for ($idx = 1; $idx -le 15; $idx++) {
        $formItems += @{ Type = "Field"; Key = "CustomAttribute$idx"; Label = "Custom attribute $idx"; ReadOnly = $false }
    }
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Custom Attributes "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))

        $isDirty = Is-FormDirty $formItems $currentValues $originalValues
        
        if ($focusedItemIndex -lt $formScrollOffset) {
            $formScrollOffset = $focusedItemIndex
        }
        if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight - 1)) {
            $formScrollOffset = $focusedItemIndex - $viewportHeight + 2
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $boxColor = 'Reset'
                $lblColor = 'Reset'
                if ($isFocused) {
                    $lblColor = 'Cyan'
                    $boxColor = 'SelectedActive'
                }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                
                $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field") {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $params = @{}
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)'"
                foreach ($item in $formItems) {
                    $k = $item.Key
                    if ($currentValues[$k] -ne $originalValues[$k]) {
                        $params[$k] = $currentValues[$k]
                        $cmdStr += " -$k '$($currentValues[$k])'"
                    }
                }
                $cmdStr += " -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress @params -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($item in $formItems) {
                    $k = $item.Key
                    $Resource.$k = $currentValues[$k]
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard changes") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}
