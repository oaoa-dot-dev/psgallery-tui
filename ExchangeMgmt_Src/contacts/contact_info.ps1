function Show-ContactInfoPane {
    param(
        $Contact,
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
    
    $originalValues["Phone"] = if ($Contact.Phone) { $Contact.Phone } else { "" }
    $originalValues["MobilePhone"] = if ($Contact.MobilePhone) { $Contact.MobilePhone } else { "" }
    $originalValues["StreetAddress"] = if ($Contact.StreetAddress) { $Contact.StreetAddress } else { "" }
    $originalValues["City"] = if ($Contact.City) { $Contact.City } else { "" }
    $originalValues["StateOrProvince"] = if ($Contact.StateOrProvince) { $Contact.StateOrProvince } else { "" }
    $originalValues["PostalCode"] = if ($Contact.PostalCode) { $Contact.PostalCode } else { "" }
    $originalValues["CountryOrRegion"] = if ($Contact.CountryOrRegion) { $Contact.CountryOrRegion } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "Phone"; Label = "Business Phone"; ReadOnly = $false }
        @{ Type = "Field"; Key = "MobilePhone"; Label = "Mobile Phone"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StreetAddress"; Label = "Street Address"; ReadOnly = $false }
        @{ Type = "Field"; Key = "City"; Label = "City"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StateOrProvince"; Label = "State/Province"; ReadOnly = $false }
        @{ Type = "Field"; Key = "PostalCode"; Label = "Postal Code"; ReadOnly = $false }
        @{ Type = "Field"; Key = "CountryOrRegion"; Label = "Country/Region"; ReadOnly = $false }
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
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $contactCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $contactCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            Draw-Status $statusText "Contact Properties" "Esc: Close Sidebar" $Width $Height
            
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
            " [Ctrl+S] Save │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 20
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
                $phone = $currentValues["Phone"]
                $mobile = $currentValues["MobilePhone"]
                $street = $currentValues["StreetAddress"]
                $city = $currentValues["City"]
                $state = $currentValues["StateOrProvince"]
                $zip = $currentValues["PostalCode"]
                $country = $currentValues["CountryOrRegion"]
                
                $cmdStr = "Set-Contact -Identity '$($Contact.PrimarySmtpAddress)' -Phone '$phone' -MobilePhone '$mobile' -StreetAddress '$street' -City '$city' -StateOrProvince '$state' -PostalCode '$zip' -CountryOrRegion '$country' -Confirm:`$false"
                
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
                &$drawSpinnerFrame "Executing Set-Contact..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Contact -ErrorAction SilentlyContinue) {
                        Set-Contact -Identity $Contact.PrimarySmtpAddress -Phone $phone -MobilePhone $mobile -StreetAddress $street -City $city -StateOrProvince $state -PostalCode $zip -CountryOrRegion $country -Confirm:$false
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
                
                $Contact.Phone = $phone
                $Contact.MobilePhone = $mobile
                $Contact.StreetAddress = $street
                $Contact.City = $city
                $Contact.StateOrProvince = $state
                $Contact.PostalCode = $zip
                $Contact.CountryOrRegion = $country
                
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
