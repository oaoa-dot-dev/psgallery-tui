function Get-MailboxList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Mailbox -ResultSize 1000 | Sort-Object DisplayName") | Out-Null
    try {
        if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            $mboxes = Get-Mailbox -ResultSize 1000 | Sort-Object DisplayName
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $mboxes) {
                if ($mboxes -is [System.Array]) {
                    $list.AddRange($mboxes)
                } else {
                    $list.Add($mboxes) | Out-Null
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 3 dummy mailboxes.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="Administrator"; PrimarySmtpAddress="admin@contoso.com"; RecipientTypeDetails="UserMailbox"; Database="DB01"; IssueWarningQuota="1.9 GB" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Test User"; PrimarySmtpAddress="testuser@contoso.com"; RecipientTypeDetails="UserMailbox"; Database="DB01"; IssueWarningQuota="1.9 GB" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Room 101"; PrimarySmtpAddress="room101@contoso.com"; RecipientTypeDetails="RoomMailbox"; Database="DB02"; IssueWarningQuota="1.9 GB" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$mailboxCols = @(
    @{ Label = "Display Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Recipient Type"; Prop = "RecipientTypeDetails"; Align = "Left"; Width = 20 }
    @{ Label = "Database"; Prop = "Database"; Align = "Left"; Width = 15 }
)


function Initialize-MailboxContactInfo {
    param(
        $mbx,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25,
        [string]$Section = "All"
    )
    if ($null -eq $mbx) { return }
    $names = if ($mbx.DisplayName) { $mbx.DisplayName -split ' ' } else { @("Mailbox", "User") }
    $first = if ($names.Count -gt 0) { $names[0] } else { "" }
    $last = if ($names.Count -gt 1) { $names[1] } else { "" }
    $email = if ($mbx.PrimarySmtpAddress) { $mbx.PrimarySmtpAddress.ToString() } else { "user@contoso.com" }
    $alias = if ($mbx.Alias) { $mbx.Alias } else { if ($email.Contains('@')) { ($email -split '@')[0] } else { $mbx.DisplayName } }
    
    $props = @{
        FirstName = $first
        LastName = $last
        Alias = $alias
        UserId = $email
        JobTitle = "Engineer"
        Department = "IT"
        Office = "Main Office"
        Manager = "Not configured"
        OfficePhone = "+1 555-0123"
        MobilePhone = "+1 555-4567"
        HomePhone = ""
        Fax = ""
        StreetAddress = ""
        City = ""
        StateOrProvince = ""
        PostalCode = ""
        CountryOrRegion = ""
        Notes = ""
    }
    
    $steps = [System.Collections.ArrayList]::new()
    $runUser = $false
    $runStats = $false
    $runSendAs = $false
    $runMailbox = $false
    $runFullAccess = $false
    $runReplies = $false
    
    if ($Section -eq "All") {
        $steps.Add("Querying Active Directory details (Get-User)...") | Out-Null
        $steps.Add("Retrieving Mailbox statistics (Get-MailboxStatistics)...") | Out-Null
        $steps.Add("Checking Send As permissions (Get-RecipientPermission)...") | Out-Null
        $steps.Add("Loading Send on Behalf settings (Get-Mailbox)...") | Out-Null
        $steps.Add("Retrieving Full Access permissions (Get-MailboxPermission)...") | Out-Null
        $steps.Add("Loading Auto-Reply configurations (Get-MailboxAutoReplyConfiguration)...") | Out-Null
        
        $runUser = $true
        $runStats = $true
        $runSendAs = $true
        $runMailbox = $true
        $runFullAccess = $true
        $runReplies = $true
        
        $stepIdxUser = 0
        $stepIdxStats = 1
        $stepIdxSendAs = 2
        $stepIdxMailbox = 3
        $stepIdxFullAccess = 4
        $stepIdxReplies = 5
    }
    elseif ($Section -eq "Contact" -or $Section -eq "Org") {
        $steps.Add("Querying Active Directory details (Get-User)...") | Out-Null
        $runUser = $true
        $stepIdxUser = 0
    }
    elseif ($Section -eq "Delegation") {
        $steps.Add("Checking Send As permissions (Get-RecipientPermission)...") | Out-Null
        $steps.Add("Loading Send on Behalf settings (Get-Mailbox)...") | Out-Null
        $steps.Add("Retrieving Full Access permissions (Get-MailboxPermission)...") | Out-Null
        
        $runSendAs = $true
        $runMailbox = $true
        $runFullAccess = $true
        
        $stepIdxSendAs = 0
        $stepIdxMailbox = 1
        $stepIdxFullAccess = 2
    }
    elseif ($Section -eq "AutoReplies") {
        $steps.Add("Loading Auto-Reply configurations (Get-MailboxAutoReplyConfiguration)...") | Out-Null
        $runReplies = $true
        $stepIdxReplies = 0
    }
    elseif ($Section -eq "Mailbox") {
        $steps.Add("Loading Mailbox configurations (Get-Mailbox)...") | Out-Null
        $runMailbox = $true
        $stepIdxMailbox = 0
    }
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress -and $steps.Count -gt 0) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Mailbox Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    if ($runUser) {
        &$stepProgress $stepIdxUser
        if (Get-Command Get-User -ErrorAction SilentlyContinue) {
            $identity = $mbx.PrimarySmtpAddress.ToString()
            $global:powershellLogs.Add("Executing: Get-User -Identity '$identity'") | Out-Null
            try {
                $user = Get-User -Identity $identity -ErrorAction Stop
                if ($user) {
                    if ($user.FirstName) { $props["FirstName"] = $user.FirstName }
                    if ($user.LastName) { $props["LastName"] = $user.LastName }
                    if ($user.Title) { $props["JobTitle"] = $user.Title }
                    if ($user.Department) { $props["Department"] = $user.Department }
                    if ($user.Office) { $props["Office"] = $user.Office }
                    if ($user.Manager) {
                        $mgrStr = $user.Manager.ToString()
                        $friendlyMgr = $null
                        if (Get-Command Get-Recipient -ErrorAction SilentlyContinue) {
                            try {
                                $rec = Get-Recipient -Identity $mgrStr -ErrorAction SilentlyContinue
                                if ($rec) {
                                    $friendlyMgr = if ($rec.DisplayName) { $rec.DisplayName } else { $rec.Name }
                                }
                            } catch {}
                        }
                        if ($null -eq $friendlyMgr) {
                            if ($mgrStr -match 'CN=([^,]+)') {
                                $friendlyMgr = $Matches[1]
                            } else {
                                $friendlyMgr = $mgrStr
                            }
                        }
                        $props["Manager"] = $friendlyMgr
                    }
                    if ($user.Phone) { $props["OfficePhone"] = $user.Phone }
                    if ($user.MobilePhone) { $props["MobilePhone"] = $user.MobilePhone }
                    if ($user.HomePhone) { $props["HomePhone"] = $user.HomePhone }
                    if ($user.Fax) { $props["Fax"] = $user.Fax }
                    if ($user.StreetAddress) { $props["StreetAddress"] = $user.StreetAddress }
                    if ($user.City) { $props["City"] = $user.City }
                    if ($user.StateOrProvince) { $props["StateOrProvince"] = $user.StateOrProvince }
                    if ($user.PostalCode) { $props["PostalCode"] = $user.PostalCode }
                    if ($user.CountryOrRegion) { $props["CountryOrRegion"] = $user.CountryOrRegion }
                    if ($user.Notes) { $props["Notes"] = $user.Notes }
                    if ($user.UserPrincipalName) { $props["UserId"] = $user.UserPrincipalName }
                }
            } catch {
                $global:powershellLogs.Add("Error fetching user details: $_") | Out-Null
            }
        }
    }
    
    foreach ($k in $props.Keys) {
        if ($null -eq $mbx.$k) {
            $mbx | Add-Member -MemberType NoteProperty -Name $k -Value $props[$k] -Force
        } else {
            $mbx.$k = $props[$k]
        }
    }
    
    # Clone and wrap GAL and EmailAddresses to be mutable NoteProperties
    $galVal = if ($null -ne $mbx.HiddenFromAddressListsEnabled) { $mbx.HiddenFromAddressListsEnabled } else { $false }
    $mbx | Add-Member -MemberType NoteProperty -Name "HiddenFromAddressListsEnabled" -Value $galVal -Force
    
    $addrList = [System.Collections.ArrayList]::new()
    if ($null -ne $mbx.EmailAddresses) {
        foreach ($addr in $mbx.EmailAddresses) {
            $addrList.Add($addr.ToString()) | Out-Null
        }
    } else {
        $addrList.Add("SMTP:$email") | Out-Null
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "EmailAddresses" -Value $addrList -Force

    # Retrieve Mailbox Usage and Last Logon statistics (live if cmdlet exists, otherwise mock)
    $statsProps = @{
        MailboxUsage = "2.60 MB / 99 GB"
        PercentUsed = "0.00% used"
        LastLogon = "15/06/2026, 8:31:34 am [PST]"
    }

    if ($runStats) {
        &$stepProgress $stepIdxStats
        if (Get-Command Get-MailboxStatistics -ErrorAction SilentlyContinue) {
            $identity = $mbx.PrimarySmtpAddress.ToString()
            $global:powershellLogs.Add("Executing: Get-MailboxStatistics -Identity '$identity'") | Out-Null
            try {
                $stats = Get-MailboxStatistics -Identity $identity -ErrorAction Stop
                if ($stats) {
                    $sizeBytes = 0
                    $sizeStr = "0.00 B"
                    if ($stats.TotalItemSize -and $stats.TotalItemSize.Value) {
                        try {
                            $sizeBytes = $stats.TotalItemSize.Value.ToBytes()
                        } catch {
                            if ($stats.TotalItemSize.ToString() -match '\((\d+) bytes\)') {
                                $sizeBytes = [int64]$Matches[1]
                            }
                        }
                        if ($sizeBytes -ge 1GB) {
                            $sizeStr = "{0:N2} GB" -f ($sizeBytes / 1GB)
                        } elseif ($sizeBytes -ge 1MB) {
                            $sizeStr = "{0:N2} MB" -f ($sizeBytes / 1MB)
                        } elseif ($sizeBytes -ge 1KB) {
                            $sizeStr = "{0:N2} KB" -f ($sizeBytes / 1KB)
                        } else {
                            $sizeStr = "$sizeBytes B"
                        }
                    }
                    
                    $quotaStr = "99 GB"
                    $quotaBytes = 99GB
                    if ($mbx.ProhibitSendReceiveQuota) {
                        $qVal = $mbx.ProhibitSendReceiveQuota
                        if ($qVal.Value) {
                            try {
                                $quotaBytes = $qVal.Value.ToBytes()
                            } catch {
                                if ($qVal.ToString() -match '\((\d+) bytes\)') {
                                    $quotaBytes = [int64]$Matches[1]
                                }
                            }
                        }
                        $quotaStr = $qVal.ToString()
                        if ($quotaStr -match '^Unlimited') {
                            $quotaStr = "Unlimited"
                            $quotaBytes = 0
                        }
                    }
                    
                    $statsProps["MailboxUsage"] = "$sizeStr / $quotaStr"
                    if ($quotaBytes -gt 0) {
                        $statsProps["PercentUsed"] = "{0:N2}% used" -f (($sizeBytes / $quotaBytes) * 100)
                    } else {
                        $statsProps["PercentUsed"] = "0.00% used"
                    }
                    
                    if ($stats.LastLogonTime) {
                        $statsProps["LastLogon"] = "$($stats.LastLogonTime.ToString('dd/MM/yyyy, h:mm:ss tt')) [PST]"
                    } else {
                        $statsProps["LastLogon"] = "Never logged on"
                    }
                }
            } catch {
                $global:powershellLogs.Add("Error fetching mailbox statistics: $_") | Out-Null
            }
        }
    }

    foreach ($k in $statsProps.Keys) {
        $mbx | Add-Member -MemberType NoteProperty -Name $k -Value $statsProps[$k] -Force
    }

    # --- DELEGATION & MAILBOX FEATURES & OTHERS INITIALIZATION ---
    $sendAsList = [System.Collections.ArrayList]::new()
    $sendOnBehalfList = [System.Collections.ArrayList]::new()
    $fullAccessList = [System.Collections.ArrayList]::new()

    if ($runSendAs) {
        &$stepProgress $stepIdxSendAs
        if (Get-Command Get-RecipientPermission -ErrorAction SilentlyContinue) {
            try {
                $perms = Get-RecipientPermission -Identity $email -ErrorAction SilentlyContinue
                foreach ($p in $perms) {
                    if ($p.Trustee -and $p.Trustee -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM|NT AUTHORITY\\NETWORK SERVICE') {
                        $sendAsList.Add($p.Trustee.ToString()) | Out-Null
                    }
                }
            } catch {}
        } else {
            $sendAsList.Add("adelev@rmcv.onmicrosoft.com") | Out-Null
        }
    }

    if ($runMailbox) {
        &$stepProgress $stepIdxMailbox
        if ($mbx.GrantSendOnBehalfTo) {
            foreach ($user in $mbx.GrantSendOnBehalfTo) {
                $sendOnBehalfList.Add($user.ToString()) | Out-Null
            }
        } elseif (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            try {
                $liveMbx = Get-Mailbox -Identity $email -ErrorAction Stop
                if ($liveMbx) {
                    if ($liveMbx.GrantSendOnBehalfTo) {
                        foreach ($user in $liveMbx.GrantSendOnBehalfTo) {
                            $sendOnBehalfList.Add($user.ToString()) | Out-Null
                        }
                    }
                    
                    # Copy other mailbox config properties live
                    $propList = @("MaxSendSize", "MaxReceiveSize", "ForwardingSmtpAddress", "DeliverToMailboxAndForward", "RequireSenderAuthenticationEnabled", "SharingPolicy", "RoleAssignmentPolicy", "RetentionPolicy", "AddressBookPolicy", "LitigationHoldEnabled", "ArchiveStatus", "RecipientLimit", "MailTip", "EmailAddresses", "HiddenFromAddressListsEnabled", "AcceptMessagesOnlyFrom", "AcceptMessagesOnlyFromDLMembers", "RejectMessagesFrom", "RejectMessagesFromDLMembers")
                    for ($idx = 1; $idx -le 15; $idx++) { $propList += "CustomAttribute$idx" }
                    foreach ($p in $propList) {
                        if ($null -ne $liveMbx.$p) {
                            $mbx.$p = $liveMbx.$p
                        }
                    }
                }
            } catch {}
        } else {
            $sendOnBehalfList.Add("alexw@rmcv.onmicrosoft.com") | Out-Null
        }
    }

    if ($runFullAccess) {
        &$stepProgress $stepIdxFullAccess
        if (Get-Command Get-MailboxPermission -ErrorAction SilentlyContinue) {
            try {
                $perms = Get-MailboxPermission -Identity $email -ErrorAction SilentlyContinue
                foreach ($p in $perms) {
                    if ($p.User -and $p.User -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM|NT AUTHORITY\\NETWORK SERVICE' -and -not $p.IsInherited) {
                        $sendVal = $p.User.ToString()
                        if ($sendVal -notmatch 'ExchangeAllHosts|S-1-5-') {
                            $fullAccessList.Add($sendVal) | Out-Null
                        }
                    }
                }
            } catch {}
        } else {
            $fullAccessList.Add("jonis@rmcv.onmicrosoft.com") | Out-Null
        }
    }

    if ($runSendAs) {
        $mbx | Add-Member -MemberType NoteProperty -Name "SendAsPermission" -Value $sendAsList -Force
    }
    if ($runMailbox) {
        $mbx | Add-Member -MemberType NoteProperty -Name "SendOnBehalfPermission" -Value $sendOnBehalfList -Force
    }
    if ($runFullAccess) {
        $mbx | Add-Member -MemberType NoteProperty -Name "FullAccessPermission" -Value $fullAccessList -Force
    }

    # Mailbox features
    $maxSend = 35840
    $maxRecv = 36864
    if ($null -ne $mbx.MaxSendSize -and $mbx.MaxSendSize -ne "") {
        if ($mbx.MaxSendSize.Value) {
            $maxSend = [int]($mbx.MaxSendSize.Value.ToKB())
        } elseif ($mbx.MaxSendSize -match '(\d+)') {
            $maxSend = [int]$Matches[1]
        }
    }
    if ($null -ne $mbx.MaxReceiveSize -and $mbx.MaxReceiveSize -ne "") {
        if ($mbx.MaxReceiveSize.Value) {
            $maxRecv = [int]($mbx.MaxReceiveSize.Value.ToKB())
        } elseif ($mbx.MaxReceiveSize -match '(\d+)') {
            $maxRecv = [int]$Matches[1]
        }
    }

    $mbx | Add-Member -MemberType NoteProperty -Name "MaxSendSize" -Value $maxSend -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "MaxReceiveSize" -Value $maxRecv -Force

    $fwdAddress = $null
    $fwdDeliver = $false
    if ($null -ne $mbx.ForwardingSmtpAddress) {
        $fwdAddress = $mbx.ForwardingSmtpAddress.ToString()
    }
    if ($null -ne $mbx.DeliverToMailboxAndForward) {
        $fwdDeliver = $mbx.DeliverToMailboxAndForward
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "ForwardingSmtpAddress" -Value $fwdAddress -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "DeliverToMailboxAndForward" -Value $fwdDeliver -Force

    $reqAuth = $false
    if ($null -ne $mbx.RequireSenderAuthenticationEnabled) {
        $reqAuth = $mbx.RequireSenderAuthenticationEnabled
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "RequireSenderAuthenticationEnabled" -Value $reqAuth -Force

    $acceptList = [System.Collections.ArrayList]::new()
    if ($null -ne $mbx.AcceptMessagesOnlyFrom) {
        foreach ($item in $mbx.AcceptMessagesOnlyFrom) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $mbx.AcceptMessagesOnlyFromDLMembers) {
        foreach ($item in $mbx.AcceptMessagesOnlyFromDLMembers) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "AcceptMessagesOnlyFromList" -Value $acceptList -Force

    $rejectList = [System.Collections.ArrayList]::new()
    if ($null -ne $mbx.RejectMessagesFrom) {
        foreach ($item in $mbx.RejectMessagesFrom) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $mbx.RejectMessagesFromDLMembers) {
        foreach ($item in $mbx.RejectMessagesFromDLMembers) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "RejectMessagesFromList" -Value $rejectList -Force

    # Policies
    $shPol = if ($mbx.SharingPolicy) { $mbx.SharingPolicy.ToString() } else { "Default Sharing Policy" }
    $rolePol = if ($mbx.RoleAssignmentPolicy) { $mbx.RoleAssignmentPolicy.ToString() } else { "Default Role Assignment Policy" }
    $retPol = if ($mbx.RetentionPolicy) { $mbx.RetentionPolicy.ToString() } else { "Default MRM Policy" }
    $abpPol = if ($mbx.AddressBookPolicy) { $mbx.AddressBookPolicy.ToString() } else { "Not configured" }

    $mbx | Add-Member -MemberType NoteProperty -Name "SharingPolicy" -Value $shPol -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "RoleAssignmentPolicy" -Value $rolePol -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "RetentionPolicy" -Value $retPol -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "AddressBookPolicy" -Value $abpPol -Force

    # Others
    for ($idx = 1; $idx -le 15; $idx++) {
        $attName = "CustomAttribute$idx"
        $attVal = ""
        if ($null -ne $mbx.$attName) {
            $attVal = $mbx.$attName.ToString()
        } elseif ($idx -eq 1) {
            $attVal = "HR-Standard"
        }
        $mbx | Add-Member -MemberType NoteProperty -Name $attName -Value $attVal -Force
    }

    $membership = [System.Collections.ArrayList]::new()
    $membership.Add("All Employees") | Out-Null
    $membership.Add("HR Team") | Out-Null
    $mbx | Add-Member -MemberType NoteProperty -Name "GroupMembership" -Value $membership -Force

    $autoReplies = @{
        State = "Disabled"
        InternalMessage = "I am out of the office."
        ExternalMessage = "I am out of the office."
        ExternalAudience = "All"
    }
    if ($runReplies) {
        &$stepProgress $stepIdxReplies
        if (Get-Command Get-MailboxAutoReplyConfiguration -ErrorAction SilentlyContinue) {
            try {
                $autoConf = Get-MailboxAutoReplyConfiguration -Identity $email -ErrorAction Stop
                if ($autoConf) {
                    $autoReplies["State"] = $autoConf.AutoReplyState.ToString()
                    $autoReplies["InternalMessage"] = $autoConf.InternalMessage
                    $autoReplies["ExternalMessage"] = $autoConf.ExternalMessage
                    if ($autoConf.ExternalAudience) {
                        $autoReplies["ExternalAudience"] = $autoConf.ExternalAudience.ToString()
                    }
                }
            } catch {}
        }
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "AutoReplyState" -Value $autoReplies["State"] -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "InternalMessage" -Value $autoReplies["InternalMessage"] -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "ExternalMessage" -Value $autoReplies["ExternalMessage"] -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "ExternalAudience" -Value $autoReplies["ExternalAudience"] -Force

    $litHold = $false
    if ($null -ne $mbx.LitigationHoldEnabled) {
        $litHold = $mbx.LitigationHoldEnabled
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "LitigationHoldEnabled" -Value $litHold -Force

    $arcStatus = "Disabled"
    if ($null -ne $mbx.ArchiveStatus -and $mbx.ArchiveStatus -ne "None") {
        $arcStatus = $mbx.ArchiveStatus.ToString()
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "ArchiveStatus" -Value $arcStatus -Force

    $recLimit = "Unlimited"
    if ($null -ne $mbx.RecipientLimit -and $mbx.RecipientLimit -ne "Unlimited") {
        $recLimit = $mbx.RecipientLimit.ToString()
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "RecipientLimit" -Value $recLimit -Force

    $mTip = "Off"
    if ($null -ne $mbx.MailTip -and $mbx.MailTip -ne "") {
        $mTip = $mbx.MailTip.ToString()
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "MailTip" -Value $mTip -Force
    
    if ($ShowProgress -and $steps.Count -gt 0) {
        Show-ProgressBox "Loading Mailbox Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}

