function Show-GroupMembersPane {
    param(
        $Group,
        [string]$Type,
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
    $originalList = [System.Collections.ArrayList]::new()
    $targetProp = $Type
    foreach ($item in $Group.$targetProp) { $originalList.Add($item.ToString()) | Out-Null }
    
    $list = [System.Collections.ArrayList]::new()
    foreach ($item in $originalList) { $list.Add($item) | Out-Null }
    
    $selectedIndex = 0
    $redrawAll = $true
    $rtd = $Group.RecipientTypeDetails.ToString()
    $isUnified = $rtd -eq "GroupMailbox" -or $rtd -match "Unified"
    
    while ($true) {
        $isDirty = $false
        if ($list.Count -ne $originalList.Count) {
            $isDirty = $true
        } else {
            for ($i = 0; $i -lt $list.Count; $i++) {
                if ($list[$i] -ne $originalList[$i]) { $isDirty = $true; break }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit $Type "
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
            " [Ctrl+S] Save │ [Enter] Add │ [Delete] Remove │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Add │ [Delete] Remove │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 4
        $y = 3
        Write-At $startX $y "$Type ($($list.Count) total):" 'Bold'
        
        $listH = $Height - 10
        $scrollOffset = 0
        if ($selectedIndex -ge ($scrollOffset + $listH)) {
            $scrollOffset = $selectedIndex - $listH + 1
        }
        if ($selectedIndex -lt $scrollOffset) {
            $scrollOffset = $selectedIndex
        }
        
        for ($i = 0; $i -lt $listH; $i++) {
            $itemIdx = $scrollOffset + $i
            $lineY = 4 + $i
            if ($lineY -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $list.Count) {
                $item = $list[$itemIdx]
                $isSel = ($itemIdx -eq $selectedIndex)
                $colType = if ($isSel) { 'SelectedActive' } else { 'Reset' }
                $dispText = "  $item"
                Write-At ($sbX + 4) $lineY $dispText.PadRight($sbWidth - 10) $colType
            } else {
                Write-At ($sbX + 4) $lineY (" " * ($sbWidth - 10))
            }
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $added = @()
                $removed = @()
                foreach ($item in $list) { if ($originalList -notcontains $item) { $added += $item } }
                foreach ($item in $originalList) { if ($list -notcontains $item) { $removed += $item } }
                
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
                    &$drawSpinnerFrame "Preparing members update..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($item in $added) {
                    $itemIdentity = Get-MemberIdentity $item
                    $cmdStr = ""
                    if ($isUnified) {
                        $cmdStr = "Add-UnifiedGroupLinks -Identity '$($Group.PrimarySmtpAddress)' -LinkType $Type -Links '$itemIdentity' -Confirm:`$false"
                    } elseif ($Type -eq "Owners") {
                        $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -ManagedBy `$(Get-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)').ManagedBy + '$itemIdentity' -Confirm:`$false"
                    } else {
                        $cmdStr = "Add-DistributionGroupMember -Identity '$($Group.PrimarySmtpAddress)' -Member '$itemIdentity' -Confirm:`$false"
                    }
                    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                    &$drawSpinnerFrame "Adding $itemIdentity..." $spinChars[0]
                    try {
                        if ($isUnified) {
                            if (Get-Command Add-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
                                Add-UnifiedGroupLinks -Identity $Group.PrimarySmtpAddress -LinkType $Type -Links $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } elseif ($Type -eq "Owners") {
                            if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                                $dg = Get-DistributionGroup -Identity $Group.PrimarySmtpAddress
                                $currentOwners = @()
                                if ($dg -and $dg.ManagedBy) { foreach ($o in $dg.ManagedBy) { $currentOwners += Get-MemberIdentity ($o.ToString()) } }
                                $currentOwners += $itemIdentity
                                Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -ManagedBy $currentOwners -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } else {
                            if (Get-Command Add-DistributionGroupMember -ErrorAction SilentlyContinue) {
                                Add-DistributionGroupMember -Identity $Group.PrimarySmtpAddress -Member $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        }
                    } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                }
                
                foreach ($item in $removed) {
                    $itemIdentity = Get-MemberIdentity $item
                    $cmdStr = ""
                    if ($isUnified) {
                        $cmdStr = "Remove-UnifiedGroupLinks -Identity '$($Group.PrimarySmtpAddress)' -LinkType $Type -Links '$itemIdentity' -Confirm:`$false"
                    } elseif ($Type -eq "Owners") {
                        $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -ManagedBy `$(Get-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)').ManagedBy -minus '$itemIdentity' -Confirm:`$false"
                    } else {
                        $cmdStr = "Remove-DistributionGroupMember -Identity '$($Group.PrimarySmtpAddress)' -Member '$itemIdentity' -Confirm:`$false"
                    }
                    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                    &$drawSpinnerFrame "Removing $itemIdentity..." $spinChars[1]
                    try {
                        if ($isUnified) {
                            if (Get-Command Remove-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
                                Remove-UnifiedGroupLinks -Identity $Group.PrimarySmtpAddress -LinkType $Type -Links $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } elseif ($Type -eq "Owners") {
                            if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                                $dg = Get-DistributionGroup -Identity $Group.PrimarySmtpAddress
                                $currentOwners = @()
                                if ($dg -and $dg.ManagedBy) { foreach ($o in $dg.ManagedBy) { $oRaw = Get-MemberIdentity ($o.ToString()); if ($oRaw -ne $itemIdentity) { $currentOwners += $oRaw } } }
                                Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -ManagedBy $currentOwners -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } else {
                            if (Get-Command Remove-DistributionGroupMember -ErrorAction SilentlyContinue) {
                                Remove-DistributionGroupMember -Identity $Group.PrimarySmtpAddress -Member $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        }
                    } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.$Type = $list
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Group $Type updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard settings", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) { $selectedIndex-- }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt ($list.Count - 1)) { $selectedIndex++ }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($list.Count -gt 0) {
                $list.RemoveAt($selectedIndex) | Out-Null
                if ($selectedIndex -ge $list.Count) { $selectedIndex = [Math]::Max(0, $list.Count - 1) }
            }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            $newUser = Show-InputBox "Add user name / email address:" "Add to Group" $Width $Height
            if ($null -ne $newUser -and $newUser.Trim() -ne "") {
                $list.Add($newUser.Trim()) | Out-Null
                $selectedIndex = $list.Count - 1
            }
            $redrawAll = $true
        }
    }
}

