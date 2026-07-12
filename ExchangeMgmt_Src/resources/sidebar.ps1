# resources/sidebar.ps1
function Show-ResourcePropertiesSidebar {
    param(
        $Resource,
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
    
    $tabs = @("General", "Booking", "Delegation", "Others")
    $activeTabIndex = 0
    $dialogFocus = 0
    
    $reset = Get-ANSIColor 'Reset'
    Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")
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
            
            $titleText = " $($Resource.DisplayName) "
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
                
                Write-At ($sbX + 4) 5 "Display name:" 'Gray'
                Write-At ($sbX + 24) 5 $Resource.DisplayName
                
                Write-At ($sbX + 4) 6 "Primary SMTP email:" 'Gray'
                Write-At ($sbX + 24) 6 $Resource.PrimarySmtpAddress
                
                Write-At ($sbX + 4) 7 "Resource Type:" 'Gray'
                Write-At ($sbX + 24) 7 $Resource.ResourceType
                
                Write-At ($sbX + 4) 8 "Capacity:" 'Gray'
                Write-At ($sbX + 24) 8 $Resource.Capacity
                
                Write-At ($sbX + 4) 9 "Department:" 'Gray'
                Write-At ($sbX + 24) 9 $Resource.Department
                
                Write-At ($sbX + 4) 10 "Company:" 'Gray'
                Write-At ($sbX + 24) 10 $Resource.Company
                
                Write-At ($sbX + 4) 11 "Address Book Policy:" 'Gray'
                Write-At ($sbX + 24) 11 $Resource.AddressBookPolicy
                
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 13 " [ Manage resource details ] " $btnColor1
                Write-At ($sbX + 36) 13 " [ Additional information ] " $btnColor2
                
                # Contact info
                Write-At ($sbX + 4) 15 "Resource Contact Information:" 'Bold'
                
                Write-At ($sbX + 4) 16 "Office/Location:" 'Gray'
                Write-At ($sbX + 24) 16 $Resource.Office
                
                Write-At ($sbX + 4) 17 "Phone number:" 'Gray'
                Write-At ($sbX + 24) 17 $Resource.Phone
                
                $fullAddr = "$($Resource.StreetAddress), $($Resource.City), $($Resource.StateOrProvince) $($Resource.PostalCode), $($Resource.CountryOrRegion)"
                Write-At ($sbX + 4) 18 "Street address:" 'Gray'
                Write-At ($sbX + 24) 18 ($fullAddr.Substring(0, [Math]::Min($fullAddr.Length, $sbWidth - 28)))
                
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 20 " [ Manage contact information ] " $btnColor3
                
                # GAL visibility
                Write-At ($sbX + 4) 22 "GAL Visibility:" 'Bold'
                $galText = if ($Resource.HiddenFromAddressListsEnabled) { "Hidden from global address list" } else { "Visible in global address list" }
                Write-At ($sbX + 4) 23 $galText 'Gray'
                
                $btnColor4 = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 25 " [ Manage GAL visibility ] " $btnColor4
            }
            "Booking" {
                Write-At ($sbX + 4) 4 "Delegate Settings:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Automate Processing:" 'Gray'
                $procText = if ($Resource.AutomateProcessing -eq "AutoAccept") { "Accept automatically" } else { "Select delegates" }
                Write-At ($sbX + 26) 5 $procText
                
                Write-At ($sbX + 4) 6 "Booking Delegates:" 'Gray'
                $delStr = if ($Resource.ResourceDelegates.Count -gt 0) { $Resource.ResourceDelegates -join ", " } else { "None" }
                if ($delStr.Length -gt ($sbWidth - 28)) { $delStr = $delStr.Substring(0, $sbWidth - 31) + "..." }
                Write-At ($sbX + 26) 6 $delStr
                
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 8 " [ Manage delegate settings ] " $btnColor1
                
                Write-At ($sbX + 4) 10 "Booking Settings:" 'Bold'
                
                Write-At ($sbX + 4) 11 "Allow repeating meetings:" 'Gray'
                Write-At ($sbX + 32) 11 (if ($Resource.AllowRepeatingMeetings) { "Yes" } else { "No" })
                
                Write-At ($sbX + 4) 12 "Only during work hours:" 'Gray'
                Write-At ($sbX + 32) 12 (if ($Resource.ScheduleOnlyDuringWorkHours) { "Yes" } else { "No" })
                
                Write-At ($sbX + 4) 13 "Decline outside limit:" 'Gray'
                Write-At ($sbX + 32) 13 (if ($Resource.EnforceSchedulingHorizon) { "Yes" } else { "No" })
                
                Write-At ($sbX + 4) 14 "Booking window (days):" 'Gray'
                Write-At ($sbX + 32) 14 $Resource.BookingWindowInDays
                
                Write-At ($sbX + 4) 15 "Maximum duration:" 'Gray'
                $hrs = [Math]::Round($Resource.MaximumDurationInMinutes / 60, 2)
                Write-At ($sbX + 32) 15 "$hrs hours"
                
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 17 " [ Manage booking settings ] " $btnColor2
            }
            "Delegation" {
                Write-At ($sbX + 4) 4 "Mailbox Delegation Permissions:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Send As Delegates:" 'Gray'
                $saStr = if ($Resource.SendAsPermission.Count -gt 0) { "$($Resource.SendAsPermission.Count) users" } else { "None" }
                Write-At ($sbX + 30) 6 $saStr
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 8 " [ Manage Send As permissions ] " $btnColor1
                
                Write-At ($sbX + 4) 11 "Send on Behalf Delegates:" 'Gray'
                $sobStr = if ($Resource.SendOnBehalfPermission.Count -gt 0) { "$($Resource.SendOnBehalfPermission.Count) users" } else { "None" }
                Write-At ($sbX + 30) 11 $sobStr
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 13 " [ Manage Send on Behalf permissions ] " $btnColor2
                
                Write-At ($sbX + 4) 16 "Full Access Delegates:" 'Gray'
                $faStr = if ($Resource.FullAccessPermission.Count -gt 0) { "$($Resource.FullAccessPermission.Count) users" } else { "None" }
                Write-At ($sbX + 30) 16 $faStr
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 18 " [ Manage Full Access permissions ] " $btnColor3
            }
            "Others" {
                Write-At ($sbX + 4) 4 "Others Settings:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Mail tip:" 'Gray'
                $tipVal = if ($Resource.MailTip -and $Resource.MailTip -ne "") { $Resource.MailTip } else { "Off" }
                if ($tipVal.Length -gt ($sbWidth - 20)) { $tipVal = $tipVal.Substring(0, $sbWidth - 23) + "..." }
                Write-At ($sbX + 20) 6 $tipVal
                
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 8 " [ Manage MailTip ] " $btnColor1
                
                Write-At ($sbX + 4) 11 "Email addresses:" 'Gray'
                $addrs = if ($Resource.EmailAddresses -and $Resource.EmailAddresses.Count -gt 0) {
                    ($Resource.EmailAddresses | ForEach-Object { $_.ToString() }) -join ", "
                } else { "None" }
                if ($addrs.Length -gt ($sbWidth - 24)) { $addrs = $addrs.Substring(0, $sbWidth - 27) + "..." }
                Write-At ($sbX + 24) 11 $addrs
                
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 13 " [ Manage email addresses ] " $btnColor2
                
                Write-At ($sbX + 4) 16 "Custom attributes:" 'Gray'
                $cnt = 0
                for ($idx = 1; $idx -le 15; $idx++) {
                    $prop = "CustomAttribute$idx"
                    if ($Resource.$prop -and $Resource.$prop -ne "") { $cnt++ }
                }
                Write-At ($sbX + 24) 16 "$cnt attributes configured" 'Gray'
                
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 18 " [ Manage custom attributes ] " $btnColor3
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = " [Esc] Close Sidebar │ [Left/Right] Change Tab │ [Enter/Space] Select Action"
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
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
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $maxFocus = 1
            if ($tabs[$activeTabIndex] -eq "General") { $maxFocus = 4 }
            if ($tabs[$activeTabIndex] -eq "Booking") { $maxFocus = 2 }
            if ($tabs[$activeTabIndex] -eq "Delegation") { $maxFocus = 3 }
            if ($tabs[$activeTabIndex] -eq "Others") { $maxFocus = 3 }
            if ($dialogFocus -lt $maxFocus) { $dialogFocus++ }
            else { $dialogFocus = 0 }
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $maxFocus = 1
            if ($tabs[$activeTabIndex] -eq "General") { $maxFocus = 4 }
            if ($tabs[$activeTabIndex] -eq "Booking") { $maxFocus = 2 }
            if ($tabs[$activeTabIndex] -eq "Delegation") { $maxFocus = 3 }
            if ($tabs[$activeTabIndex] -eq "Others") { $maxFocus = 3 }
            if ($dialogFocus -gt 0) { $dialogFocus-- }
            else { $dialogFocus = $maxFocus }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($dialogFocus -gt 0) {
                switch ($tabs[$activeTabIndex]) {
                    "General" {
                        if ($dialogFocus -eq 1) {
                            Show-ResourceDetailsPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-ResourceAdditionalInfoPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 3) {
                            Show-ResourceContactInfoPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 4) {
                            Show-ResourceGalVisibilityPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Booking" {
                        if ($dialogFocus -eq 1) {
                            Show-ResourceBookingDelegatesPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-ResourceBookingSettingsPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Delegation" {
                        if ($dialogFocus -eq 1) {
                            Show-DelegationPane $Resource "SendAs" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-DelegationPane $Resource "SendOnBehalf" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 3) {
                            Show-DelegationPane $Resource "FullAccess" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Others" {
                        if ($dialogFocus -eq 1) {
                            Show-ResourceMailTipPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-ResourceEmailAddressesPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 3) {
                            Show-ResourceCustomAttributesPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                }
                $redrawAll = $true
            }
        }
    }
}
