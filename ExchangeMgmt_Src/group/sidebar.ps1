function Show-GroupPropertiesSidebar {
    param(
        $Group,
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
    
    # Run the progress loading popup
    Initialize-GroupInfo $Group -ShowProgress $true -Width $Width -Height $Height
    
    $rtd = $Group.RecipientTypeDetails.ToString()
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        $groupType = "Unified"
        $tabs = @("General", "Members", "Settings")
    } elseif ($rtd -eq "DynamicDistributionGroup" -or $rtd -match "Dynamic") {
        $groupType = "Dynamic"
        $tabs = @("General", "Members", "Delivery management", "Message approval")
    } elseif ($rtd -eq "MailUniversalSecurityGroup" -or $rtd -match "Security") {
        $groupType = "Security"
        $tabs = @("General", "Members", "Settings")
    } else {
        $groupType = "Distribution"
        $tabs = @("General", "Members", "Settings")
    }
    
    $activeTabIndex = 0
    $dialogFocus = 0 # 0: Tabs, 1+: Buttons
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            # Draw group tabs bar
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $groupTabs = @("Microsoft 365", "Distribution list", "Dynamic distribution list", "Mail-enabled security")
            $tabBarX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabBarX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabBarX 2 $tabName 'Header'
                }
                $tabBarX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            # Draw Sidebar borders
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        # Title
        $displayName = if ($Group.DisplayName) { $Group.DisplayName } else { "Group" }
        $titleText = " $displayName "
        $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
        Write-At $titleX 1 $titleText 'SelectedActive'
        
        # Draw Tabs inside sidebar
        $tabX = $sbX + 2
        for ($t = 0; $t -lt $tabs.Count; $t++) {
            $tabName = " $($tabs[$t]) "
            if ($t -eq $activeTabIndex) {
                if ($dialogFocus -eq 0) {
                    Write-At $tabX 3 $tabName 'SelectedActive'
                } else {
                    Write-At $tabX 3 $tabName 'SelectedInactive'
                }
            } else {
                Write-At $tabX 3 $tabName 'Header'
            }
            $tabX += $tabName.Length + 1
        }
        Write-At ($sbX + 2) 4 ("─" * ($sbWidth - 4)) 'Gray'
        
        $contentY = 5
        $contentH = $Height - 8
        for ($cy = $contentY; $cy -le ($Height - 4); $cy++) {
            Write-At ($sbX + 2) $cy (" " * ($sbWidth - 4))
        }
        
        $currentTab = $tabs[$activeTabIndex]
        
        switch ($currentTab) {
            "General" {
                # Statistics at the top
                $ownersCount = if ($Group.Owners) { $Group.Owners.Count } else { 0 }
                $membersCount = if ($Group.Members) { $Group.Members.Count } else { 0 }
                $ownerWord = if ($ownersCount -eq 1) { "owner" } else { "owners" }
                $memberWord = if ($membersCount -eq 1) { "member" } else { "members" }
                $statsText = ""
                if ($groupType -eq "Unified") {
                    $statsText = "$($Group.AccessType.ToLower()) group  │  $ownersCount $ownerWord  │  $membersCount $memberWord"
                } else {
                    $statsText = "$($Group.GroupType.ToLower())  │  $ownersCount $ownerWord  │  $membersCount $memberWord"
                }
                Write-At ($sbX + 4) $contentY $statsText 'Gray'
                Write-At ($sbX + 4) ($contentY + 1) ("─" * ($sbWidth - 8)) 'Gray'
                
                $y = $contentY + 2
                Write-At ($sbX + 4) $y "General Information" 'Bold'
                $y++
                
                Write-At ($sbX + 4) $y "Name" 'Bold'
                if ($groupType -ne "Dynamic") {
                    Write-At ($sbX + 40) $y "Alias" 'Bold'
                }
                $y++
                
                Write-At ($sbX + 4) $y "$($Group.DisplayName)"
                if ($groupType -ne "Dynamic") {
                    Write-At ($sbX + 40) $y "$($Group.Alias)"
                }
                $y += 2
                
                Write-At ($sbX + 4) $y "Description" 'Bold'
                $y++
                $wrappedDesc = Wrap-Text "$($Group.Description)" ($sbWidth - 8)
                for ($i = 0; $i -lt $wrappedDesc.Count; $i++) {
                    if ($y -ge ($Height - 12)) { break }
                    Write-At ($sbX + 4) $y $wrappedDesc[$i]
                    $y++
                }
                $y++
                
                # Button 1: Manage general info
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $y " [ Manage general info ] " $btnColor
                $y += 2
                
                # Email addresses list
                Write-At ($sbX + 4) $y "Email Addresses" 'Bold'
                $y++
                
                $primaryEmail = $Group.PrimarySmtpAddress
                $aliases = [System.Collections.ArrayList]::new()
                foreach ($addr in $Group.EmailAddresses) {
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
                    if ($prefix -eq "SMTP" -or $val -eq $primaryEmail) {
                        $primaryEmail = $val
                    } else {
                        $aliases.Add("$($prefix):$val") | Out-Null
                    }
                }
                
                Write-At ($sbX + 4) $y "Primary: $primaryEmail" 'Reset'
                $y++
                if ($aliases.Count -gt 0) {
                    $aliasesStr = "Aliases: " + ($aliases -join ", ")
                    $wrappedAliases = Wrap-Text $aliasesStr ($sbWidth - 8)
                    foreach ($line in $wrappedAliases) {
                        if ($y -ge ($Height - 7)) { break }
                        Write-At ($sbX + 4) $y $line 'Gray'
                        $y++
                    }
                } else {
                    Write-At ($sbX + 4) $y "Aliases: None" 'Gray'
                    $y++
                }
                $y++
                
                # Button 2: Manage email addresses
                $btnEmailColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $y " [ Manage email addresses ] " $btnEmailColor
                
                # Created On display at the bottom
                Write-At ($sbX + 4) ($Height - 5) "Created on: $($Group.WhenCreated)" 'Gray'
            }
            "Members" {
                if ($groupType -eq "Dynamic") {
                    Write-At ($sbX + 4) $contentY "Recipient Filter Rules" 'Bold'
                    
                    $wrappedRules = Wrap-Text "$($Group.RecipientFilter)" ($sbWidth - 8)
                    $dy = $contentY + 2
                    for ($i = 0; $i -lt $wrappedRules.Count; $i++) {
                        if ($dy -ge ($Height - 6)) { break }
                        Write-At ($sbX + 4) $dy $wrappedRules[$i]
                        $dy++
                    }
                    
                    $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) ($Height - 5) " [ Manage membership rules ] " $btnColor
                } else {
                    Write-At ($sbX + 4) $contentY "Group Ownership & Members" 'Bold'
                    
                    $ownersCount = if ($Group.Owners) { $Group.Owners.Count } else { 0 }
                    $membersCount = if ($Group.Members) { $Group.Members.Count } else { 0 }
                    
                    Write-At ($sbX + 4) ($contentY + 2) "Owners count: $ownersCount"
                    Write-At ($sbX + 4) ($contentY + 3) "Members count: $membersCount"
                    
                    $dy = $contentY + 5
                    Write-At ($sbX + 4) $dy "Owners (ManagedBy):" 'Bold'
                    $ownersList = if ($Group.Owners) { $Group.Owners -join ", " } else { "None" }
                    $wrappedOwners = Wrap-Text $ownersList ($sbWidth - 8)
                    foreach ($line in $wrappedOwners) {
                        if ($dy -ge ($Height - 9)) { break }
                        $dy++
                        Write-At ($sbX + 4) $dy $line 'Gray'
                    }
                    
                    $dy += 2
                    Write-At ($sbX + 4) $dy "Members:" 'Bold'
                    $membersList = if ($Group.Members) { $Group.Members -join ", " } else { "None" }
                    $wrappedMembers = Wrap-Text $membersList ($sbWidth - 8)
                    foreach ($line in $wrappedMembers) {
                        if ($dy -ge ($Height - 6)) { break }
                        $dy++
                        Write-At ($sbX + 4) $dy $line 'Gray'
                    }
                    
                    $btnOwnersColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    $btnMembersColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                    
                    Write-At ($sbX + 4) ($Height - 5) " [ Manage owners ] " $btnOwnersColor
                    Write-At ($sbX + 40) ($Height - 5) " [ Manage members ] " $btnMembersColor
                }
            }
            "Settings" {
                Write-At ($sbX + 4) $contentY "Group Settings" 'Bold'
                
                if ($groupType -eq "Unified") {
                    $extVal = if ($Group.AllowExternalSenders) { "Allow external senders to email this group: Yes" } else { "Allow external senders to email this group: No" }
                    Write-At ($sbX + 4) ($contentY + 1) $extVal
                    
                    $copyVal = if ($Group.SendCopiesToMembers) { "Send copies of group conversations/events to members: Yes" } else { "Send copies of group conversations/events to members: No" }
                    Write-At ($sbX + 4) ($contentY + 2) $copyVal
                    
                    $galVal = if ($Group.HiddenFromAddressListsEnabled) { "Hide this group from the global address list: Yes" } else { "Hide this group from the global address list: No" }
                    Write-At ($sbX + 4) ($contentY + 3) $galVal
                    
                    $outVal = if ($Group.HiddenFromExchangeClientsEnabled) { "Hide this group from outlook: Yes" } else { "Hide this group from outlook: No" }
                    Write-At ($sbX + 4) ($contentY + 4) $outVal
                    
                    $privVal = "Privacy: $($Group.AccessType)"
                    Write-At ($sbX + 4) ($contentY + 5) $privVal
                    
                    $btnSettingsColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) ($contentY + 7) " [ Manage settings ] " $btnSettingsColor
                    
                    # Delivery Management Section
                    $y = $contentY + 9
                    Write-At ($sbX + 4) $y "Delivery Management" 'Bold'
                    $y++
                    
                    $acceptCount = if ($Group.AcceptMessagesOnlyFromList) { $Group.AcceptMessagesOnlyFromList.Count } else { 0 }
                    $rejectCount = if ($Group.RejectMessagesFromList) { $Group.RejectMessagesFromList.Count } else { 0 }
                    
                    $acceptText = if ($acceptCount -eq 0) { "Accept messages from: All senders" } else { "Accept messages from: $acceptCount selected sender(s)" }
                    $rejectText = if ($rejectCount -eq 0) { "Block messages from: None" } else { "Block messages from: $rejectCount selected sender(s)" }
                    
                    Write-At ($sbX + 4) $y $acceptText 'Gray'
                    $y++
                    Write-At ($sbX + 4) $y $rejectText 'Gray'
                    $y++
                    
                    $btnDeliveryColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Manage delivery settings ] " $btnDeliveryColor
                    
                    # Delegation Section
                    $y += 2
                    Write-At ($sbX + 4) $y "Delegation" 'Bold'
                    $y++
                    
                    $sendAsCount = if ($Group.SendAsPermission) { $Group.SendAsPermission.Count } else { 0 }
                    $sendOnBehalfCount = if ($Group.SendOnBehalfPermission) { $Group.SendOnBehalfPermission.Count } else { 0 }
                    
                    Write-At ($sbX + 4) $y "Send As permissions: $sendAsCount user(s)" 'Gray'
                    $y++
                    Write-At ($sbX + 4) $y "Send on Behalf permissions: $sendOnBehalfCount user(s)" 'Gray'
                    $y++
                    
                    $btnDelegatesColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Manage delegates ] " $btnDelegatesColor
                } else {
                    $y = $contentY
                    
                    # General Section
                    Write-At ($sbX + 4) $y "General" 'Bold'
                    $y++
                    $galVal = if ($Group.HiddenFromAddressListsEnabled) { "Hide from global address list: Yes" } else { "Hide from global address list: No" }
                    Write-At ($sbX + 4) $y $galVal 'Gray'
                    $y++
                    $btnGeneralColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit general settings ] " $btnGeneralColor
                    $y += 2
                    
                    # Delivery Management Section
                    Write-At ($sbX + 4) $y "Delivery Management" 'Bold'
                    $y++
                    $senderOpt = if ($Group.AllowExternalSenders) { "Sender options: Inside and outside organization" } else { "Sender options: Only inside organization" }
                    Write-At ($sbX + 4) $y $senderOpt 'Gray'
                    $y++
                    $acceptCount = if ($Group.AcceptMessagesOnlyFromList) { $Group.AcceptMessagesOnlyFromList.Count } else { 0 }
                    $rejectCount = if ($Group.RejectMessagesFromList) { $Group.RejectMessagesFromList.Count } else { 0 }
                    $specSenders = "Accept: $acceptCount sender(s)  │  Block: $rejectCount sender(s)"
                    Write-At ($sbX + 4) $y $specSenders 'Gray'
                    $y++
                    $btnDeliveryColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit delivery management ] " $btnDeliveryColor
                    $y += 2
                    
                    # Message Approval Section
                    Write-At ($sbX + 4) $y "Message Approval" 'Bold'
                    $y++
                    $modStatus = if ($Group.ModerationEnabled) { "Moderation: Enabled" } else { "Moderation: Disabled" }
                    $modsCount = if ($Group.Moderators) { $Group.Moderators.Count } else { 0 }
                    Write-At ($sbX + 4) $y "$modStatus  │  Moderators: $modsCount user(s)" 'Gray'
                    $y++
                    $btnApprovalColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit message approval ] " $btnApprovalColor
                    $y += 2
                    
                    # Membership Approvals Section
                    Write-At ($sbX + 4) $y "Membership Approvals" 'Bold'
                    $y++
                    $joinRest = if ($null -ne $Group.MemberJoinRestriction) { $Group.MemberJoinRestriction } else { "Closed" }
                    $deptRest = if ($null -ne $Group.MemberDepartRestriction) { $Group.MemberDepartRestriction } else { "Closed" }
                    Write-At ($sbX + 4) $y "Join: $joinRest  │  Depart: $deptRest" 'Gray'
                    $y++
                    $btnMemberColor = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit membership approvals ] " $btnMemberColor
                }
            }
            "Delivery management" {
                Write-At ($sbX + 4) $contentY "Delivery Management" 'Bold'
                
                $delVal = if ($Group.AllowExternalSenders) { "Senders inside and outside organization" } else { "Only senders inside organization" }
                Write-At ($sbX + 4) ($contentY + 2) "Who can send messages to this group:" 'Bold'
                Write-At ($sbX + 4) ($contentY + 3) $delVal 'Gray'
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage delivery settings ] " $btnColor
            }
            "Message approval" {
                Write-At ($sbX + 4) $contentY "Message Approval (Moderation)" 'Bold'
                
                $modVal = if ($Group.ModerationEnabled) { "Requires moderator approval for all messages" } else { "No moderation required" }
                Write-At ($sbX + 4) ($contentY + 2) "Message moderation status:" 'Bold'
                Write-At ($sbX + 4) ($contentY + 3) $modVal 'Gray'
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage moderation ] " $btnColor
            }
        }
        
        Write-At ($sbX + 2) ($Height - 3) ("─" * ($sbWidth - 4)) 'Gray'
        if ($dialogFocus -eq 0) {
            $shortcuts = " [Esc] Close │ [Left/Right] Tab │ [Ctrl+L] Logs │ [Down/Enter] Select"
        } else {
            $shortcuts = " [Esc] Back │ [Space/Enter] Edit Selected │ [Ctrl+L] Logs │ [Arrows] Navigate"
        }
        $paddedShortcuts = $shortcuts.PadRight($sbWidth - 4)
        Write-At ($sbX + 2) ($Height - 2) $paddedShortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($dialogFocus -eq 0) {
            if ($key.Key -eq 'Escape') {
                break
            } elseif ($key.Key -eq 'LeftArrow') {
                $activeTabIndex--
                if ($activeTabIndex -lt 0) { $activeTabIndex = $tabs.Count - 1 }
            } elseif ($key.Key -eq 'RightArrow') {
                $activeTabIndex++
                if ($activeTabIndex -ge $tabs.Count) { $activeTabIndex = 0 }
            } elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab') {
                $dialogFocus = 1
            }
        } else {
            if ($key.Key -eq 'Escape') {
                $dialogFocus = 0
            } else {
                # Determine max focus in current tab
                $maxFocus = 1
                if ($currentTab -eq "General") {
                    $maxFocus = 2
                }
                elseif ($currentTab -eq "Members" -and $groupType -ne "Dynamic") {
                    $maxFocus = 2
                }
                elseif ($currentTab -eq "Settings") {
                    if ($groupType -eq "Unified") {
                        $maxFocus = 3
                    } else {
                        $maxFocus = 4
                    }
                }
                
                if ($key.Key -eq 'UpArrow') {
                    if ($dialogFocus -gt 1) {
                        $dialogFocus--
                    } else {
                        $dialogFocus = 0
                    }
                } elseif ($key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab') {
                    if ($dialogFocus -lt $maxFocus) {
                        $dialogFocus++
                    } else {
                        $dialogFocus = 0
                    }
                } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                    switch ($currentTab) {
                        "General" {
                            if ($dialogFocus -eq 1) {
                                Show-GroupGeneralInfoPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            } elseif ($dialogFocus -eq 2) {
                                Show-GroupEmailAddressesPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            }
                        }
                        "Members" {
                            if ($groupType -eq "Dynamic") {
                                if ($dialogFocus -eq 1) {
                                    Show-DynamicGroupRulesPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                }
                            } else {
                                if ($dialogFocus -eq 1) {
                                    Show-GroupMembersPane $Group "Owners" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 2) {
                                    Show-GroupMembersPane $Group "Members" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                }
                            }
                        }
                        "Settings" {
                            if ($groupType -eq "Unified") {
                                if ($dialogFocus -eq 1) {
                                    Show-GroupSettingsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 2) {
                                    Show-GroupDeliveryRestrictionsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 3) {
                                    # Pop a dialogue first to ask user if they want to manage Send As or Send on Behalf
                                    $choices = [System.Collections.ArrayList]@("Send As", "Send on Behalf")
                                    $choice = Show-ListSelectionDialog "Choose delegation type to manage:" "Group Delegation" $choices 0 $Width $Height
                                    if ($choice -eq 0) {
                                        Show-GroupDelegatesPane $Group "SendAs" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                    } elseif ($choice -eq 1) {
                                        Show-GroupDelegatesPane $Group "SendOnBehalf" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                    }
                                }
                            } else {
                                if ($dialogFocus -eq 1) {
                                    Show-DistributionGroupGeneralSettingsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 2) {
                                    Show-GroupDeliveryRestrictionsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 3) {
                                    Show-GroupMessageApprovalPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 4) {
                                    Show-GroupMembershipApprovalsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                }
                            }
                        }
                        "Delivery management" {
                            if ($dialogFocus -eq 1) {
                                Show-GroupDeliveryRestrictionsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            }
                        }
                        "Message approval" {
                            if ($dialogFocus -eq 1) {
                                Show-GroupSettingsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            }
                        }
                    }
                    
                    # Refresh the group data with progress bar
                    Initialize-GroupInfo $Group -ShowProgress $true -Width $Width -Height $Height
                    $redrawAll = $true
                }
            }
        }
    }
}

