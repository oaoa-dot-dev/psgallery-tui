function Manage-DelegatesSubEditor {
    param(
        [System.Collections.ArrayList]$DelegatesList,
        [int]$Width,
        [int]$Height
    )
    $boxW = 60
    $boxH = 15
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $selIdx = 0
    $subRedraw = $true
    
    while ($true) {
        if ($subRedraw) {
            Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
            for ($y = 1; $y -lt ($boxH - 1); $y++) {
                Write-At $boxX ($boxY + $y) ("║" + (" " * ($boxW - 2)) + "║") 'White'
            }
            Write-At $boxX ($boxY + $boxH - 1) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
            Write-At ($boxX + [int](($boxW - " Manage Booking Delegates ".Length) / 2)) $boxY " Manage Booking Delegates " 'SelectedActive'
            
            $subRedraw = $false
        }
        
        $listStartY = $boxY + 2
        $listH = $boxH - 5
        for ($i = 0; $i -lt $listH; $i++) {
            $ly = $listStartY + $i
            Write-At ($boxX + 2) $ly (" " * ($boxW - 4))
        }
        
        $addFocused = ($selIdx -eq 0)
        $addBtnCol = if ($addFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($boxX + 4) $listStartY " ✚ Add Delegate " $addBtnCol
        
        for ($i = 0; $i -lt $DelegatesList.Count; $i++) {
            $item = $DelegatesList[$i]
            $ly = $listStartY + 2 + $i
            if ($ly -ge ($boxY + $boxH - 2)) { break }
            
            $rowFocused = ($selIdx -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            Write-At ($boxX + 4) $ly ("  " + $item).PadRight($boxW - 8) $rowColor
        }
        
        $shortcuts = " [Esc] Done │ [Enter] Add │ [Del] Remove"
        Write-At ($boxX + 2) ($boxY + $boxH - 2) $shortcuts.PadRight($boxW - 4) 'Header'
        
        Set-Cursor 0 0
        $k = [Console]::ReadKey($true)
        if ($k.Key -eq 'Escape') {
            break
        }
        elseif ($k.Key -eq 'UpArrow') {
            if ($selIdx -gt 0) { $selIdx-- }
        }
        elseif ($k.Key -eq 'DownArrow') {
            if ($selIdx -lt $DelegatesList.Count) { $selIdx++ }
        }
        elseif ($k.Key -eq 'Enter') {
            if ($selIdx -eq 0) {
                $newDel = Show-InputBox "Enter delegate identity (Email or Alias):" "Add Delegate" $Width $Height
                if ($null -ne $newDel -and $newDel.Trim().Length -gt 0) {
                    $val = $newDel.Trim()
                    if ($DelegatesList -notcontains $val) {
                        $DelegatesList.Add($val) | Out-Null
                    }
                }
                $subRedraw = $true
            }
        }
        elseif ($k.Key -eq 'Delete') {
            if ($selIdx -gt 0 -and $selIdx -le $DelegatesList.Count) {
                $DelegatesList.RemoveAt($selIdx - 1)
                if ($selIdx -gt $DelegatesList.Count) { $selIdx = $DelegatesList.Count }
            }
        }
    }
}

function Show-ResourceBookingDelegatesPane {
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
    
    $isAuto = ($Resource.AutomateProcessing -eq "AutoAccept")
    $originalValues["AutoAccept"] = $isAuto
    
    $originalDelegates = [System.Collections.ArrayList]::new()
    if ($Resource.ResourceDelegates) {
        foreach ($d in $Resource.ResourceDelegates) { $originalDelegates.Add($d.ToString()) | Out-Null }
    }
    $currentDelegates = [System.Collections.ArrayList]::new()
    foreach ($d in $originalDelegates) { $currentDelegates.Add($d) | Out-Null }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "AutoAccept"; Label = "Accept automatically" }
        @{ Type = "Action"; Key = "ManageDelegates"; Label = "Booking Delegates"; ButtonText = "[ Manage Delegates (Press Enter) ]" }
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
        if ($currentDelegates.Count -ne $originalDelegates.Count) {
            $isDirty = $true
        } else {
            for ($i = 0; $i -lt $currentDelegates.Count; $i++) {
                if ($currentDelegates[$i] -ne $originalDelegates[$i]) {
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
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Delegate Settings "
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
            " [Ctrl+S] Save │ [Enter] Edit/Action │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit/Action │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 24
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                if ($item.Type -eq "Action") {
                    $dispVal = $item.ButtonText
                    Write-At ($startX + $labelWidth) $y $dispVal $boxColor
                } elseif ($item.Type -eq "Toggle") {
                    $val = $currentValues[$item.Key]
                    $dispVal = if ($val) { "[X] Yes" } else { "[ ] No" }
                    Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
                }
            }
        }
        
        Set-Cursor 0 0
        [Console]::Write("$ESC[?25l")
        [Console]::CursorVisible = $false
        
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
                $isAutoAccept = $currentValues["AutoAccept"]
                $automate = if ($isAutoAccept) { "AutoAccept" } else { "AutoUpdate" }
                
                $delParamStr = ""
                if ($currentDelegates.Count -gt 0) {
                    $delParamStr = "@(" + (($currentDelegates | ForEach-Object { "'" + (Get-MemberIdentity $_) + "'" }) -join ", ") + ")"
                } else {
                    $delParamStr = "`$null"
                }
                
                $cmdStr = "Set-CalendarProcessing -Identity '$($Resource.PrimarySmtpAddress)' -AutomateProcessing '$automate' -ResourceDelegates $delParamStr -Confirm:`$false"
                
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
                &$drawSpinnerFrame "Executing Set-CalendarProcessing..." $spinChars[0]
                
                try {
                    if (Get-Command Set-CalendarProcessing -ErrorAction SilentlyContinue) {
                        $delList = [System.Collections.ArrayList]::new()
                        foreach ($d in $currentDelegates) {
                            $delList.Add((Get-MemberIdentity $d)) | Out-Null
                        }
                        Set-CalendarProcessing -Identity $Resource.PrimarySmtpAddress -AutomateProcessing $automate -ResourceDelegates $delList -Confirm:$false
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
                
                $Resource.AutomateProcessing = $automate
                $Resource.ResourceDelegates = $currentDelegates
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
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
            $focusedItem = $formItems[$focusedItemIndex]
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
                if ($focusedItem.Key -eq "AutoAccept" -and -not $currentValues["AutoAccept"]) {
                    $noticeItems = [System.Collections.ArrayList]@("Yes", "No")
                    $choice = Show-ListSelectionDialog "Manage booking delegates now?" "Booking Delegates" $noticeItems 0 $Width $Height
                    if ($choice -eq 0) {
                        Manage-DelegatesSubEditor -DelegatesList $currentDelegates -Width $Width -Height $Height
                    }
                    $redrawAll = $true
                }
            }
            elseif ($focusedItem.Type -eq "Action" -and $focusedItem.Key -eq "ManageDelegates") {
                Manage-DelegatesSubEditor -DelegatesList $currentDelegates -Width $Width -Height $Height
                $redrawAll = $true
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceBookingSettingsPane {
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
    
    $originalValues["AllowRepeatingMeetings"] = if ($null -ne $Resource.AllowRepeatingMeetings) { [bool]$Resource.AllowRepeatingMeetings } else { $true }
    $originalValues["ScheduleOnlyDuringWorkHours"] = if ($null -ne $Resource.ScheduleOnlyDuringWorkHours) { [bool]$Resource.ScheduleOnlyDuringWorkHours } else { $false }
    $originalValues["EnforceSchedulingHorizon"] = if ($null -ne $Resource.EnforceSchedulingHorizon) { [bool]$Resource.EnforceSchedulingHorizon } else { $true }
    
    $originalValues["BookingWindowInDays"] = if ($null -ne $Resource.BookingWindowInDays) { $Resource.BookingWindowInDays.ToString() } else { "180" }
    
    $hrs = 24
    if ($null -ne $Resource.MaximumDurationInMinutes) {
        $hrs = [Math]::Round($Resource.MaximumDurationInMinutes / 60, 2)
    }
    $originalValues["MaximumDurationInHours"] = $hrs.ToString()
    $originalValues["AdditionalResponse"] = if ($null -ne $Resource.AdditionalResponse) { $Resource.AdditionalResponse.ToString() } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "AllowRepeatingMeetings"; Label = "Allow repeated meetings"; ReadOnly = $false }
        @{ Type = "Toggle"; Key = "ScheduleOnlyDuringWorkHours"; Label = "Only during work hours"; ReadOnly = $false }
        @{ Type = "Toggle"; Key = "EnforceSchedulingHorizon"; Label = "Decline outside limit"; ReadOnly = $false }
        @{ Type = "Field"; Key = "BookingWindowInDays"; Label = "Booking window (days)"; ReadOnly = $false }
        @{ Type = "Field"; Key = "MaximumDurationInHours"; Label = "Max duration (hours)"; ReadOnly = $false }
        @{ Type = "Field"; Key = "AdditionalResponse"; Label = "Reply text to organizer"; ReadOnly = $false }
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
            
            $titleText = " Edit Booking Settings "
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
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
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
                
                $isFieldDisabled = $false
                if ($item.Key -eq "BookingWindowInDays" -or $item.Key -eq "MaximumDurationInHours") {
                    if (-not $currentValues["EnforceSchedulingHorizon"]) {
                        $isFieldDisabled = $true
                    }
                }
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                
                $lblColor = if ($isFieldDisabled) { 'Gray' } elseif ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFieldDisabled) { 'Gray' } elseif ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                $val = $currentValues[$item.Key]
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
        $isCurrentDisabled = $false
        if ($focusedItem.Key -eq "BookingWindowInDays" -or $focusedItem.Key -eq "MaximumDurationInHours") {
            if (-not $currentValues["EnforceSchedulingHorizon"]) {
                $isCurrentDisabled = $true
            }
        }
        
        if ($focusedItem.Type -eq "Field" -and -not $isCurrentDisabled) {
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
                $allowRepeating = $currentValues["AllowRepeatingMeetings"]
                $workHours = $currentValues["ScheduleOnlyDuringWorkHours"]
                $enforceHorizon = $currentValues["EnforceSchedulingHorizon"]
                
                $windowVal = 180
                [int]::TryParse($currentValues["BookingWindowInDays"], [ref]$windowVal) | Out-Null
                
                $durHrsVal = 24.0
                [double]::TryParse($currentValues["MaximumDurationInHours"], [ref]$durHrsVal) | Out-Null
                $durMinsVal = [int]($durHrsVal * 60)
                
                $additionalResp = $currentValues["AdditionalResponse"]
                $addAdditional = ($additionalResp -ne "")
                
                $cmdStr = "Set-CalendarProcessing -Identity '$($Resource.PrimarySmtpAddress)' -AllowRepeatingMeetings `$($allowRepeating) -ScheduleOnlyDuringWorkHours `$($workHours) -EnforceSchedulingHorizon `$($enforceHorizon) -BookingWindowInDays $windowVal -MaximumDurationInMinutes $durMinsVal -AdditionalResponse '$additionalResp' -AddAdditionalResponse `$($addAdditional) -Confirm:`$false"
                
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
                &$drawSpinnerFrame "Executing Set-CalendarProcessing..." $spinChars[0]
                
                try {
                    if (Get-Command Set-CalendarProcessing -ErrorAction SilentlyContinue) {
                        Set-CalendarProcessing -Identity $Resource.PrimarySmtpAddress -AllowRepeatingMeetings $allowRepeating -ScheduleOnlyDuringWorkHours $workHours -EnforceSchedulingHorizon $enforceHorizon -BookingWindowInDays $windowVal -MaximumDurationInMinutes $durMinsVal -AdditionalResponse $additionalResp -AddAdditionalResponse $addAdditional -Confirm:$false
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
                
                $Resource.AllowRepeatingMeetings = $allowRepeating
                $Resource.ScheduleOnlyDuringWorkHours = $workHours
                $Resource.EnforceSchedulingHorizon = $enforceHorizon
                $Resource.BookingWindowInDays = $windowVal
                $Resource.MaximumDurationInMinutes = $durMinsVal
                $Resource.AdditionalResponse = $additionalResp
                $Resource.AddAdditionalResponse = $addAdditional
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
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
            $attempts = 0
            do {
                $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
                $focusedItem = $formItems[$focusedItemIndex]
                $isCurrentDisabled = $false
                if ($focusedItem.Key -eq "BookingWindowInDays" -or $focusedItem.Key -eq "MaximumDurationInHours") {
                    if (-not $currentValues["EnforceSchedulingHorizon"]) {
                        $isCurrentDisabled = $true
                    }
                }
                $attempts++
            } while ($isCurrentDisabled -and $attempts -lt $formItems.Count)
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $attempts = 0
            do {
                $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
                $focusedItem = $formItems[$focusedItemIndex]
                $isCurrentDisabled = $false
                if ($focusedItem.Key -eq "BookingWindowInDays" -or $focusedItem.Key -eq "MaximumDurationInHours") {
                    if (-not $currentValues["EnforceSchedulingHorizon"]) {
                        $isCurrentDisabled = $true
                    }
                }
                $attempts++
            } while ($isCurrentDisabled -and $attempts -lt $formItems.Count)
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
                if ($focusedItem.Key -eq "EnforceSchedulingHorizon" -and -not $currentValues["EnforceSchedulingHorizon"]) {
                    if ($focusedItemIndex -eq 3 -or $focusedItemIndex -eq 4) {
                        $focusedItemIndex = 5
                    }
                }
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field" -and -not $isCurrentDisabled) {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field" -and -not $isCurrentDisabled) {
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
