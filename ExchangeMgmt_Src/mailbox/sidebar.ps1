function Show-MailboxPropertiesSidebar {
    param(
        $Mailbox,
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
    
    $tabs = @("General", "Email addresses", "Organization", "Delegation", "Mailbox", "Others")
    $activeTabIndex = 0
    $dialogFocus = 0
    
    $reset = Get-ANSIColor 'Reset'
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height
            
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
        $displayName = if ($null -ne $Mailbox -and $Mailbox.DisplayName) { $Mailbox.DisplayName } else { "Mailbox" }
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
        
        switch ($tabs[$activeTabIndex]) {
            "General" {
                Write-At ($sbX + 4) $contentY "Contact information" 'Bold'
                
                # Row 1: First name / Last name
                Write-At ($sbX + 4) ($contentY + 2) "First name" 'Bold'
                Write-At ($sbX + 40) ($contentY + 2) "Last name" 'Bold'
                Write-At ($sbX + 4) ($contentY + 3) "$($Mailbox.FirstName)"
                Write-At ($sbX + 40) ($contentY + 3) "$($Mailbox.LastName)"
                
                # Row 2: Display name / Alias
                Write-At ($sbX + 4) ($contentY + 5) "Display name" 'Bold'
                Write-At ($sbX + 40) ($contentY + 5) "Alias" 'Bold'
                Write-At ($sbX + 4) ($contentY + 6) "$($Mailbox.DisplayName)"
                Write-At ($sbX + 40) ($contentY + 6) "$($Mailbox.Alias)"
                
                # Row 3: User ID / Mobile phone
                Write-At ($sbX + 4) ($contentY + 8) "User ID" 'Bold'
                Write-At ($sbX + 40) ($contentY + 8) "Mobile phone" 'Bold'
                Write-At ($sbX + 4) ($contentY + 9) "$($Mailbox.UserId)"
                Write-At ($sbX + 40) ($contentY + 9) "$($Mailbox.MobilePhone)"
                
                # Row 4: Manage contact information button
                $btnContactColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($contentY + 11) " [ Manage contact information ] " $btnContactColor
                
                # Draw two-column layout below
                Write-At ($sbX + 4) ($contentY + 13) ("─" * ($sbWidth - 8)) 'Gray'
                
                # Column 1: GAL
                Write-At ($sbX + 4) ($contentY + 14) "Hide from global address list (GAL)" 'Bold'
                $galVal = if ($Mailbox.HiddenFromAddressListsEnabled) { "Yes" } else { "No" }
                Write-At ($sbX + 4) ($contentY + 15) $galVal
                $btnGalColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($contentY + 16) " [ Manage hide from GAL ] " $btnGalColor
                
                # Column 2: Email addresses (No button anymore, just label and value)
                Write-At ($sbX + 40) ($contentY + 14) "Email addresses" 'Bold'
                $primaryEmail = if ($Mailbox.PrimarySmtpAddress) { $Mailbox.PrimarySmtpAddress.ToString() } else { "None" }
                Write-At ($sbX + 40) ($contentY + 15) $primaryEmail
                
                # Mailbox Usage & Last Logon
                Write-At ($sbX + 4) ($contentY + 18) ("─" * ($sbWidth - 8)) 'Gray'
                Write-At ($sbX + 4) ($contentY + 19) "Mailbox Usage: $($Mailbox.MailboxUsage)" 'Bold'
                Write-At ($sbX + 4) ($contentY + 20) "$($Mailbox.PercentUsed)" 'Gray'
                Write-At ($sbX + 4) ($contentY + 21) "Last Logon:    $($Mailbox.LastLogon)"
            }
            "Email addresses" {
                Write-At ($sbX + 4) $contentY "Email Address Types" 'Bold'
                
                $addrY = $contentY + 2
                if ($null -ne $Mailbox.EmailAddresses -and $Mailbox.EmailAddresses.Count -gt 0) {
                    foreach ($addr in $Mailbox.EmailAddresses) {
                        if ($addrY -ge ($Height - 6)) { break }
                        if ($addr -like "SMTP:*") {
                            $cleanAddr = $addr -replace '^SMTP:', ''
                            Write-At ($sbX + 4) $addrY "SMTP (Primary)        $cleanAddr" 'Info'
                        } else {
                            $cleanAddr = $addr -replace '^smtp:', ''
                            Write-At ($sbX + 4) $addrY "smtp                  $cleanAddr" 'Gray'
                        }
                        $addrY++
                    }
                } else {
                    Write-At ($sbX + 4) $addrY "No email addresses configured" 'Gray'
                }
                
                $btnEmailColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage email address types ] " $btnEmailColor
            }
            "Organization" {
                Write-At ($sbX + 4) $contentY "Job Title:            $($Mailbox.JobTitle)"
                Write-At ($sbX + 4) ($contentY + 1) "Department:           $($Mailbox.Department)"
                Write-At ($sbX + 4) ($contentY + 2) "Office:               $($Mailbox.Office)"
                Write-At ($sbX + 4) ($contentY + 3) "Manager:              $($Mailbox.Manager)"
                
                $btnOrgColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage organization information ] " $btnOrgColor
            }
            "Delegation" {
                $sendAsCount = if ($null -ne $Mailbox.SendAsPermission) { $Mailbox.SendAsPermission.Count } else { 0 }
                $sendOnBehalfCount = if ($null -ne $Mailbox.SendOnBehalfPermission) { $Mailbox.SendOnBehalfPermission.Count } else { 0 }
                $fullAccessCount = if ($null -ne $Mailbox.FullAccessPermission) { $Mailbox.FullAccessPermission.Count } else { 0 }

                $dy = $contentY
                
                # Send as card
                Write-At ($sbX + 4) $dy "Send as ($sendAsCount)" 'Bold'
                $wrappedSendAs = Wrap-Text "The Send as permission allows the delegate to send an email from this mailbox. Message will appear to have been sent from this mailbox owner." ($sbWidth - 8)
                foreach ($line in $wrappedSendAs) {
                    $dy++
                    Write-At ($sbX + 4) $dy $line 'Gray'
                }
                $dy++
                $btnSendAsColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $dy " [ Manage Send as ] " $btnSendAsColor

                $dy += 2
                # Send on behalf card
                Write-At ($sbX + 4) $dy "Send on behalf ($sendOnBehalfCount)" 'Bold'
                $wrappedSendOnBehalf = Wrap-Text "The Send on Behalf permission allows the delegate to send email on behalf of this mailbox. The From line in any message sent by a delegate indicates that the message was sent by the delegate on behalf of the mailbox owner." ($sbWidth - 8)
                foreach ($line in $wrappedSendOnBehalf) {
                    $dy++
                    Write-At ($sbX + 4) $dy $line 'Gray'
                }
                $dy++
                $btnSendOnBehalfColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $dy " [ Manage Send on behalf ] " $btnSendOnBehalfColor

                $dy += 2
                # Full Access card
                Write-At ($sbX + 4) $dy "Read and manage (Full Access) ($fullAccessCount)" 'Bold'
                $wrappedFullAccess = Wrap-Text "The Full Access permission allows a delegate to open this mailbox and behave as the mailbox owner." ($sbWidth - 8)
                foreach ($line in $wrappedFullAccess) {
                    $dy++
                    Write-At ($sbX + 4) $dy $line 'Gray'
                }
                $dy++
                $btnFullAccessColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $dy " [ Manage Full Access ] " $btnFullAccessColor
            }
            "Mailbox" {
                $fy = $contentY
                Write-At ($sbX + 4) $fy "Mail flow settings" 'Bold'
                
                # 1. Message size restriction
                $fy++
                Write-At ($sbX + 4) $fy "Message size restriction" 'Bold'
                $fy++
                $sizeText = "The values for maximum sent size is set to: $($Mailbox.MaxSendSize) (kB) and for received to: $($Mailbox.MaxReceiveSize) (kB)"
                $wrappedSize = Wrap-Text $sizeText ($sbWidth - 8)
                foreach ($line in $wrappedSize) {
                    Write-At ($sbX + 4) $fy $line 'Gray'
                    $fy++
                }
                $btnSizeColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage message size restriction ] " $btnSizeColor
                
                # 2. Email forwarding
                $fy += 2
                Write-At ($sbX + 4) $fy "Email forwarding" 'Bold'
                $fy++
                $fwdVal = if ($null -ne $Mailbox.ForwardingSmtpAddress) { "Forwarding to: $($Mailbox.ForwardingSmtpAddress)" } else { "No forwarding options set currently" }
                Write-At ($sbX + 4) $fy $fwdVal 'Gray'
                $fy++
                $btnFwdColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage email forwarding ] " $btnFwdColor
                
                # 3. Message delivery restriction
                $fy += 2
                Write-At ($sbX + 4) $fy "Message delivery restriction" 'Bold'
                $fy++
                $delVal = "Set to default to receive message from all senders and block message from no senders"
                if ($Mailbox.RequireSenderAuthenticationEnabled) {
                    $delVal = "Require all senders to be authenticated. Set to block message from no senders."
                }
                $wrappedDel = Wrap-Text $delVal ($sbWidth - 8)
                foreach ($line in $wrappedDel) {
                    Write-At ($sbX + 4) $fy $line 'Gray'
                    $fy++
                }
                $btnDelColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage message delivery restriction ] " $btnDelColor
                
                # 4. Mailbox policies
                $fy += 2
                Write-At ($sbX + 4) $fy "Mailbox policies" 'Bold'
                $fy++
                Write-At ($sbX + 4) $fy "Sharing policy:          $($Mailbox.SharingPolicy)" 'Gray'
                $fy++
                Write-At ($sbX + 4) $fy "Role assignment policy:  $($Mailbox.RoleAssignmentPolicy)" 'Gray'
                $fy++
                Write-At ($sbX + 4) $fy "Retention policy:        $($Mailbox.RetentionPolicy)" 'Gray'
                $fy++
                Write-At ($sbX + 4) $fy "Address book policy:     $($Mailbox.AddressBookPolicy)" 'Gray'
                $fy++
                $btnPolColor = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage mailbox policies ] " $btnPolColor
            }
            "Others" {
                $oy = $contentY
                
                # Row 1
                # Col 1: Custom attributes
                Write-At ($sbX + 4) $oy "Custom attributes" 'Bold'
                Write-At ($sbX + 4) ($oy + 1) "Custom attributes" 'Gray'
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Custom attributes ] " $btnColor1

                # Col 2: Member of
                Write-At ($sbX + 47) $oy "Member of" 'Bold'
                Write-At ($sbX + 47) ($oy + 1) "Group membership" 'Gray'
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Group membership ] " $btnColor2

                $oy += 4
                # Row 2
                # Col 1: Automatic replies
                Write-At ($sbX + 4) $oy "Automatic replies" 'Bold'
                $autoStatus = if ($Mailbox.AutoReplyState) { $Mailbox.AutoReplyState } else { "Disabled" }
                Write-At ($sbX + 4) ($oy + 1) $autoStatus 'Gray'
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Manage automatic replies ] " $btnColor3

                # Col 2: Recover deleted items
                Write-At ($sbX + 47) $oy "Recover deleted items" 'Bold'
                Write-At ($sbX + 47) ($oy + 1) "Recover deleted items" 'Gray'
                $btnColor4 = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Recover deleted items ] " $btnColor4

                $oy += 4
                # Row 3
                # Col 1: Convert to shared mailbox
                Write-At ($sbX + 4) $oy "Convert to shared mailbox" 'Bold'
                Write-At ($sbX + 4) ($oy + 1) "Convert to shared mailbox" 'Gray'
                $btnColor5 = if ($dialogFocus -eq 5) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Convert to shared mailbox ] " $btnColor5

                # Col 2: Litigation hold
                Write-At ($sbX + 47) $oy "Litigation hold" 'Bold'
                $litStatus = if ($Mailbox.LitigationHoldEnabled) { "Enabled" } else { "Disabled" }
                Write-At ($sbX + 47) ($oy + 1) $litStatus 'Gray'
                $btnColor6 = if ($dialogFocus -eq 6) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Manage litigation hold ] " $btnColor6

                $oy += 4
                # Row 4
                # Col 1: Mailbox archive
                Write-At ($sbX + 4) $oy "Mailbox archive" 'Bold'
                $arcStatus = if ($Mailbox.ArchiveStatus) { $Mailbox.ArchiveStatus } else { "Disabled" }
                Write-At ($sbX + 4) ($oy + 1) $arcStatus 'Gray'
                $btnColor7 = if ($dialogFocus -eq 7) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Manage mailbox archive ] " $btnColor7

                # Col 2: Recipient limit
                Write-At ($sbX + 47) $oy "Recipient limit" 'Bold'
                $limVal = if ($Mailbox.RecipientLimit) { "Limit: $($Mailbox.RecipientLimit)" } else { "Limit: Unlimited" }
                Write-At ($sbX + 47) ($oy + 1) $limVal 'Gray'
                $btnColor8 = if ($dialogFocus -eq 8) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Set recipient limit ] " $btnColor8

                $oy += 4
                # Row 5
                # Col 1: Mail tip
                Write-At ($sbX + 4) $oy "Mail tip" 'Bold'
                $tipStatus = if ($Mailbox.MailTip) { "On" } else { "Off" }
                Write-At ($sbX + 4) ($oy + 1) $tipStatus 'Gray'
                $btnColor9 = if ($dialogFocus -eq 9) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Manage mail tip ] " $btnColor9
            }
        }
        
        Write-At ($sbX + 2) ($Height - 3) ("─" * ($sbWidth - 4)) 'Gray'
        if ($dialogFocus -eq 0) {
            $shortcuts = " [Esc] Close | [Left/Right] Tab | [Ctrl+L] Logs | [Down/Enter] Enter"
        } else {
            $shortcuts = " [Esc] Back | [Space/Enter] Open Selected | [Ctrl+L] Logs | [Arrows] Navigate"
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
                switch ($tabs[$activeTabIndex]) {
                    "General" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 1
                            }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-ContactInfoEditPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Contact"
                            } elseif ($dialogFocus -eq 2) {
                                Show-HideFromGalPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Email addresses" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-EmailAddressesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Organization" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-OrgInfoEditPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Org"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Delegation" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 1
                            } elseif ($dialogFocus -eq 3) {
                                $dialogFocus = 2
                            }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 3
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            $dialogFocus++
                            if ($dialogFocus -gt 3) { $dialogFocus = 0 }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-DelegationPane $Mailbox "SendAs" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
                            } elseif ($dialogFocus -eq 2) {
                                Show-DelegationPane $Mailbox "SendOnBehalf" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
                            } elseif ($dialogFocus -eq 3) {
                                Show-DelegationPane $Mailbox "FullAccess" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Mailbox" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 1
                            } elseif ($dialogFocus -eq 3) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 4) {
                                $dialogFocus = 3
                            }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 3
                            } elseif ($dialogFocus -eq 3) {
                                $dialogFocus = 4
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            $dialogFocus++
                            if ($dialogFocus -gt 4) { $dialogFocus = 0 }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-MessageSizePane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 2) {
                                Show-EmailForwardingPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 3) {
                                Show-DeliveryRestrictionsPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 4) {
                                Show-MailboxPoliciesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Others" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1 -or $dialogFocus -eq 2) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 3) { $dialogFocus = 1 }
                              elseif ($dialogFocus -eq 4) { $dialogFocus = 2 }
                              elseif ($dialogFocus -eq 5) { $dialogFocus = 3 }
                              elseif ($dialogFocus -eq 6) { $dialogFocus = 4 }
                              elseif ($dialogFocus -eq 7) { $dialogFocus = 5 }
                              elseif ($dialogFocus -eq 8) { $dialogFocus = 6 }
                              elseif ($dialogFocus -eq 9) { $dialogFocus = 7 }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) { $dialogFocus = 3 }
                            elseif ($dialogFocus -eq 2) { $dialogFocus = 4 }
                            elseif ($dialogFocus -eq 3) { $dialogFocus = 5 }
                            elseif ($dialogFocus -eq 4) { $dialogFocus = 6 }
                            elseif ($dialogFocus -eq 5) { $dialogFocus = 7 }
                            elseif ($dialogFocus -eq 6) { $dialogFocus = 8 }
                            elseif ($dialogFocus -eq 7) { $dialogFocus = 9 }
                            elseif ($dialogFocus -eq 8) { $dialogFocus = 9 }
                        } elseif ($key.Key -eq 'LeftArrow') {
                            if ($dialogFocus -eq 2) { $dialogFocus = 1 }
                            elseif ($dialogFocus -eq 4) { $dialogFocus = 3 }
                            elseif ($dialogFocus -eq 6) { $dialogFocus = 5 }
                            elseif ($dialogFocus -eq 8) { $dialogFocus = 7 }
                        } elseif ($key.Key -eq 'RightArrow') {
                            if ($dialogFocus -eq 1) { $dialogFocus = 2 }
                            elseif ($dialogFocus -eq 3) { $dialogFocus = 4 }
                            elseif ($dialogFocus -eq 5) { $dialogFocus = 6 }
                            elseif ($dialogFocus -eq 7) { $dialogFocus = 8 }
                        } elseif ($key.Key -eq 'Tab') {
                            $dialogFocus++
                            if ($dialogFocus -gt 9) { $dialogFocus = 0 }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-CustomAttributesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 2) {
                                Show-MemberOfPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 3) {
                                Show-AutoRepliesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "AutoReplies"
                            } elseif ($dialogFocus -eq 4) {
                                Show-RecoverDeletedItemsPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            } elseif ($dialogFocus -eq 5) {
                                Show-ConvertToSharedPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            } elseif ($dialogFocus -eq 6) {
                                Show-LitigationHoldPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 7) {
                                Show-MailboxArchivePane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 8) {
                                Show-RecipientLimitPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 9) {
                                Show-MailTipPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                }
            }
        }
    }
}


