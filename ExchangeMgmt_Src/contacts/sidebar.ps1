# contacts/sidebar.ps1
function Show-ContactPropertiesSidebar {
    param(
        $Contact,
        [int]$Width,
        [int]$Height,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $sbWidth = 91
    if ($sbWidth -gt ($Width - 4)) { $sbWidth = $Width - 4 }
    if ($sbWidth -lt 50) { $sbWidth = 50 }
    
    $sbX = $Width - $sbWidth - 2
    if ($sbX -lt 0) { $sbX = 0 }
    
    $tabs = @("General", "Contact Information")
    $activeTabIndex = 0
    $dialogFocus = 0
    
    $reset = Get-ANSIColor 'Reset'
    Initialize-ContactInfo $Contact -ShowProgress $true -Width $Width -Height $Height
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $contactCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $contactCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Contact Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " $($Contact.DisplayName) "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $redrawAll = $false
        }
        
        # Tabs
        $tabX = $sbX + 3
        for ($t = 0; $t -lt $tabs.Count; $t++) {
            $tabName = " $($tabs[$t]) "
            if ($t -eq $activeTabIndex) {
                if ($dialogFocus -eq 0) {
                    Write-At $tabX 2 $tabName 'SelectedActive'
                } else {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                }
            } else {
                Write-At $tabX 2 $tabName 'Header'
            }
            $tabX += $tabName.Length + 2
        }
        
        # Clear body area
        for ($y = 3; $y -le ($Height - 4); $y++) {
            Write-At ($sbX + 2) $y (" " * ($sbWidth - 4))
        }
        
        switch ($tabs[$activeTabIndex]) {
            "General" {
                Write-At ($sbX + 4) 4 "General Settings:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Display name:" 'Gray'
                Write-At ($sbX + 26) 6 $Contact.DisplayName
                
                Write-At ($sbX + 4) 8 "First name:" 'Gray'
                Write-At ($sbX + 26) 8 $Contact.FirstName
                
                Write-At ($sbX + 4) 10 "Last name:" 'Gray'
                Write-At ($sbX + 26) 10 $Contact.LastName
                
                Write-At ($sbX + 4) 12 "Alias:" 'Gray'
                Write-At ($sbX + 26) 12 $Contact.Alias
                
                Write-At ($sbX + 4) 14 "Contact Type:" 'Gray'
                Write-At ($sbX + 26) 14 $Contact.ContactType
                
                Write-At ($sbX + 4) 16 "External email:" 'Gray'
                Write-At ($sbX + 26) 16 $Contact.ExternalEmailAddress
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) 19 "  [ Manage general info ]  " $btnColor
            }
            "Contact Information" {
                Write-At ($sbX + 4) 4 "Contact Details:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Business Phone:" 'Gray'
                Write-At ($sbX + 24) 6 $Contact.Phone
                
                Write-At ($sbX + 4) 8 "Mobile Phone:" 'Gray'
                Write-At ($sbX + 24) 8 $Contact.MobilePhone
                
                Write-At ($sbX + 4) 10 "Street Address:" 'Gray'
                Write-At ($sbX + 24) 10 $Contact.StreetAddress
                
                Write-At ($sbX + 4) 12 "City:" 'Gray'
                Write-At ($sbX + 24) 12 $Contact.City
                
                Write-At ($sbX + 4) 14 "State/Province:" 'Gray'
                Write-At ($sbX + 24) 14 $Contact.StateOrProvince
                
                Write-At ($sbX + 4) 16 "Zip/Postal Code:" 'Gray'
                Write-At ($sbX + 24) 16 $Contact.PostalCode
                
                Write-At ($sbX + 4) 18 "Country/Region:" 'Gray'
                Write-At ($sbX + 24) 18 $Contact.CountryOrRegion
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) 21 "  [ Manage contact info ]  " $btnColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = " [Esc] Close Sidebar │ [Left/Right] Change Tab │ [Enter/Space] Select Action"
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($key.Key -eq 'Escape') {
            break
        }
        elseif ($key.Key -eq 'LeftArrow' -and $dialogFocus -eq 0) {
            $activeTabIndex--
            if ($activeTabIndex -lt 0) { $activeTabIndex = $tabs.Count - 1 }
        }
        elseif ($key.Key -eq 'RightArrow' -and $dialogFocus -eq 0) {
            $activeTabIndex++
            if ($activeTabIndex -ge $tabs.Count) { $activeTabIndex = 0 }
        }
        elseif ($key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab') {
            if ($dialogFocus -eq 0) { $dialogFocus = 1 }
            else { $dialogFocus = 0 }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($dialogFocus -eq 1) { $dialogFocus = 0 }
            else { $dialogFocus = 1 }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($dialogFocus -eq 1) {
                switch ($tabs[$activeTabIndex]) {
                    "General" {
                        Show-ContactGeneralInfoPane $Contact $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        Initialize-ContactInfo $Contact -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Contact Information" {
                        Show-ContactInfoPane $Contact $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        Initialize-ContactInfo $Contact -ShowProgress $true -Width $Width -Height $Height
                    }
                }
                $redrawAll = $true
            }
        }
    }
}
