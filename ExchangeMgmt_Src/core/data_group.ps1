function Get-GroupList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Recipient -ResultSize 1000 -Filter ...") | Out-Null
    try {
        if (Get-Command Get-Recipient -ErrorAction SilentlyContinue) {
            $recipients = Get-Recipient -ResultSize 1000 -Filter "RecipientType -eq 'MailUniversalDistributionGroup' -or RecipientType -eq 'MailUniversalSecurityGroup' -or RecipientType -eq 'DynamicDistributionGroup' -or RecipientTypeDetails -eq 'GroupMailbox'" -ErrorAction Stop
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $recipients) {
                if ($recipients -is [System.Array]) {
                    $list.AddRange($recipients)
                } else {
                    $list.Add($recipients) | Out-Null
                }
            }
            foreach ($item in $list) {
                if ($null -eq $item.GroupType) {
                    $typeStr = "Distribution list"
                    $rtd = if ($null -ne $item.RecipientTypeDetails) { $item.RecipientTypeDetails.ToString() } else { "" }
                    if ($rtd -match "Security") { $typeStr = "Mail-enabled security" }
                    elseif ($rtd -match "Dynamic") { $typeStr = "Dynamic distribution" }
                    elseif ($rtd -match "GroupMailbox|Unified") { $typeStr = "Microsoft 365 group" }
                    $item | Add-Member -MemberType NoteProperty -Name "GroupType" -Value $typeStr -Force
                }
            }
            return $list
        } elseif (Get-Command Get-DistributionGroup -ErrorAction SilentlyContinue) {
            $groups = Get-DistributionGroup -ResultSize 1000
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $groups) {
                if ($groups -is [System.Array]) {
                    $list.AddRange($groups)
                } else {
                    $list.Add($groups) | Out-Null
                }
            }
            # Assign friendly GroupType property
            foreach ($item in $list) {
                if ($null -eq $item.GroupType) {
                    $item | Add-Member -MemberType NoteProperty -Name "GroupType" -Value "Distribution list" -Force
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 4 dummy groups.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="All Employees Group"; PrimarySmtpAddress="allemployees@contoso.com"; RecipientTypeDetails="MailUniversalDistributionGroup"; GroupType="Distribution list" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="HR Executives"; PrimarySmtpAddress="hrexec@contoso.com"; RecipientTypeDetails="GroupMailbox"; GroupType="Microsoft 365 group" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Security Leads"; PrimarySmtpAddress="secleads@contoso.com"; RecipientTypeDetails="MailUniversalSecurityGroup"; GroupType="Mail-enabled security" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Dynamic Sales"; PrimarySmtpAddress="dynsales@contoso.com"; RecipientTypeDetails="DynamicDistributionGroup"; GroupType="Dynamic distribution" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error querying groups: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$groupCols = @(
    @{ Label = "Group Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Group Type"; Prop = "GroupType"; Align = "Left"; Width = 25 }
)

# --- CATEGORIES TREE ---

function Initialize-GroupInfo {
    param(
        $grp,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25
    )
    if ($null -eq $grp) { return }
    
    $steps = [System.Collections.ArrayList]@(
        "Querying Group properties..."
        "Retrieving Group ownership..."
        "Loading Group membership lists..."
        "Retrieving policies & restrictions..."
    )
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Group Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    $desc = "Manage members and permissions of group $($grp.DisplayName)"
    $alias = if ($grp.Alias) { $grp.Alias } else { ($grp.PrimarySmtpAddress -split '@')[0] }
    $owners = [System.Collections.ArrayList]@("Administrator (admin@contoso.com)")
    $members = [System.Collections.ArrayList]@("Adele Vance (AdeleV@rmcv.onmicrosoft.com)", "Alex Wilber (AlexW@rmcv.onmicrosoft.com)", "Joni Sherman (JoniS@rmcv.onmicrosoft.com)")
    $allowExt = $false
    $sendCopy = $true
    $deliveryRestriction = "OnlySendersInside"
    $moderationEnabled = $false
    $moderators = [System.Collections.ArrayList]@()
    $recipientFilter = "Users with department IT"
    
    $hiddenFromGal = $false
    $hiddenFromOutlook = $false
    $accessType = "Public"
    $whenCreated = "12/05/2026 10:14:02 AM"
    
    $acceptMessagesOnlyFrom = $null
    $acceptMessagesOnlyFromDLMembers = $null
    $rejectMessagesFrom = $null
    $rejectMessagesFromDLMembers = $null
    
    $memberJoinRestriction = "ApprovalRequired"
    $memberDepartRestriction = "Closed"
    $sendModeratorNotifications = "Always"
    $bypassModeratorAnnouncement = $false
    
    $sendAsPermission = [System.Collections.ArrayList]@()
    $sendOnBehalfPermission = [System.Collections.ArrayList]@()
    
    $email = $grp.PrimarySmtpAddress
    $rtd = $grp.RecipientTypeDetails.ToString()
    
    &$stepProgress 0
    $liveGroup = $null
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        if (Get-Command Get-UnifiedGroup -ErrorAction SilentlyContinue) {
            $global:powershellLogs.Add("Executing: Get-UnifiedGroup -Identity '$email'") | Out-Null
            try {
                $liveGroup = Get-UnifiedGroup -Identity $email -ErrorAction Stop
                if ($liveGroup) {
                    if ($liveGroup.Notes) { $desc = $liveGroup.Notes }
                    if ($liveGroup.Alias) { $alias = $liveGroup.Alias }
                    $allowExt = $liveGroup.RequireSenderAuthenticationEnabled -eq $false
                    if ($null -ne $liveGroup.HiddenFromAddressListsEnabled) { $hiddenFromGal = $liveGroup.HiddenFromAddressListsEnabled }
                    if ($null -ne $liveGroup.HiddenFromExchangeClientsEnabled) { $hiddenFromOutlook = $liveGroup.HiddenFromExchangeClientsEnabled }
                    if ($null -ne $liveGroup.AccessType) { $accessType = $liveGroup.AccessType.ToString() }
                    if ($null -ne $liveGroup.AutoSubscribeNewMembers) { $sendCopy = $liveGroup.AutoSubscribeNewMembers }
                    if ($null -ne $liveGroup.WhenCreated) { $whenCreated = $liveGroup.WhenCreated.ToString() }
                    
                    $acceptMessagesOnlyFrom = $liveGroup.AcceptMessagesOnlyFrom
                    $acceptMessagesOnlyFromDLMembers = $liveGroup.AcceptMessagesOnlyFromDLMembers
                    $rejectMessagesFrom = $liveGroup.RejectMessagesFrom
                    $rejectMessagesFromDLMembers = $liveGroup.RejectMessagesFromDLMembers
                }
            } catch {}
        }
    } else {
        if (Get-Command Get-DistributionGroup -ErrorAction SilentlyContinue) {
            $global:powershellLogs.Add("Executing: Get-DistributionGroup -Identity '$email'") | Out-Null
            try {
                $liveGroup = Get-DistributionGroup -Identity $email -ErrorAction Stop
                if ($liveGroup) {
                    if ($liveGroup.Description) { $desc = $liveGroup.Description }
                    if ($liveGroup.Alias) { $alias = $liveGroup.Alias }
                    $allowExt = $liveGroup.RequireSenderAuthenticationEnabled -eq $false
                    $moderationEnabled = $liveGroup.ModerationEnabled
                    if ($null -ne $liveGroup.HiddenFromAddressListsEnabled) { $hiddenFromGal = $liveGroup.HiddenFromAddressListsEnabled }
                    if ($null -ne $liveGroup.WhenCreated) { $whenCreated = $liveGroup.WhenCreated.ToString() }
                    if ($null -ne $liveGroup.MemberJoinRestriction) { $memberJoinRestriction = $liveGroup.MemberJoinRestriction.ToString() }
                    if ($null -ne $liveGroup.MemberDepartRestriction) { $memberDepartRestriction = $liveGroup.MemberDepartRestriction.ToString() }
                    if ($null -ne $liveGroup.SendModeratorNotifications) { $sendModeratorNotifications = $liveGroup.SendModeratorNotifications.ToString() }
                    if ($null -ne $liveGroup.BypassModeratorAnnouncement) { $bypassModeratorAnnouncement = $liveGroup.BypassModeratorAnnouncement }
                    
                    if ($liveGroup.Moderators) {
                        $moderators.Clear()
                        foreach ($m in $liveGroup.Moderators) {
                            $moderators.Add((Get-FriendlyGroupMemberName $m)) | Out-Null
                        }
                    }
                    
                    $acceptMessagesOnlyFrom = $liveGroup.AcceptMessagesOnlyFrom
                    $acceptMessagesOnlyFromDLMembers = $liveGroup.AcceptMessagesOnlyFromDLMembers
                    $rejectMessagesFrom = $liveGroup.RejectMessagesFrom
                    $rejectMessagesFromDLMembers = $liveGroup.RejectMessagesFromDLMembers
                }
            } catch {}
        }
    }
    
    &$stepProgress 1
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        if (Get-Command Get-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
            try {
                $links = Get-UnifiedGroupLinks -Identity $email -LinkType Owners -ErrorAction SilentlyContinue
                if ($links) {
                    $owners.Clear()
                    foreach ($l in $links) { $owners.Add((Get-FriendlyGroupMemberName $l)) | Out-Null }
                }
            } catch {}
        }
    } else {
        if (Get-Command Get-DistributionGroup -ErrorAction SilentlyContinue) {
            try {
                $dg = Get-DistributionGroup -Identity $email -ErrorAction SilentlyContinue
                if ($dg -and $dg.ManagedBy) {
                    $owners.Clear()
                    foreach ($o in $dg.ManagedBy) { $owners.Add((Get-FriendlyGroupMemberName $o)) | Out-Null }
                }
            } catch {}
        }
    }
    
    &$stepProgress 2
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        if (Get-Command Get-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
            try {
                $links = Get-UnifiedGroupLinks -Identity $email -LinkType Members -ErrorAction SilentlyContinue
                if ($links) {
                    $members.Clear()
                    foreach ($l in $links) { $members.Add((Get-FriendlyGroupMemberName $l)) | Out-Null }
                }
            } catch {}
        }
    } else {
        if (Get-Command Get-DistributionGroupMember -ErrorAction SilentlyContinue) {
            try {
                $mems = Get-DistributionGroupMember -Identity $email -ErrorAction SilentlyContinue
                if ($mems) {
                    $members.Clear()
                    foreach ($m in $mems) { $members.Add((Get-FriendlyGroupMemberName $m)) | Out-Null }
                }
            } catch {}
        }
    }
    
    &$stepProgress 3
    if ($rtd -eq "DynamicDistributionGroup") {
        if (Get-Command Get-DynamicDistributionGroup -ErrorAction SilentlyContinue) {
            try {
                $ddg = Get-DynamicDistributionGroup -Identity $email -ErrorAction SilentlyContinue
                if ($ddg) {
                    $recipientFilter = $ddg.RecipientFilter
                }
            } catch {}
        }
    }
    
    # Query Send on Behalf
    if ($liveGroup -and $liveGroup.GrantSendOnBehalfTo) {
        foreach ($user in $liveGroup.GrantSendOnBehalfTo) { $sendOnBehalfPermission.Add($user.ToString()) | Out-Null }
    } else {
        $sendOnBehalfPermission.Add("admin@contoso.com") | Out-Null
    }

    # Query Send As
    if (Get-Command Get-RecipientPermission -ErrorAction SilentlyContinue) {
        try {
            $perms = Get-RecipientPermission -Identity $email -ErrorAction SilentlyContinue
            foreach ($p in $perms) {
                if ($p.Trustee -and $p.Trustee -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM|NT AUTHORITY\\NETWORK SERVICE') {
                    $sendAsPermission.Add($p.Trustee.ToString()) | Out-Null
                }
            }
        } catch {}
    } else {
        $sendAsPermission.Add("admin@contoso.com") | Out-Null
    }
    
    $grp | Add-Member -MemberType NoteProperty -Name "Description" -Value $desc -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Alias" -Value $alias -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Owners" -Value $owners -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Members" -Value $members -Force
    $grp | Add-Member -MemberType NoteProperty -Name "AllowExternalSenders" -Value $allowExt -Force
    $grp | Add-Member -MemberType NoteProperty -Name "SendCopiesToMembers" -Value $sendCopy -Force
    $grp | Add-Member -MemberType NoteProperty -Name "DeliveryRestriction" -Value $deliveryRestriction -Force
    $grp | Add-Member -MemberType NoteProperty -Name "ModerationEnabled" -Value $moderationEnabled -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Moderators" -Value $moderators -Force
    $grp | Add-Member -MemberType NoteProperty -Name "RecipientFilter" -Value $recipientFilter -Force
    
    $grp | Add-Member -MemberType NoteProperty -Name "MemberJoinRestriction" -Value $memberJoinRestriction -Force
    $grp | Add-Member -MemberType NoteProperty -Name "MemberDepartRestriction" -Value $memberDepartRestriction -Force
    $grp | Add-Member -MemberType NoteProperty -Name "SendModeratorNotifications" -Value $sendModeratorNotifications -Force
    $grp | Add-Member -MemberType NoteProperty -Name "BypassModeratorAnnouncement" -Value $bypassModeratorAnnouncement -Force
    
    $grp | Add-Member -MemberType NoteProperty -Name "HiddenFromAddressListsEnabled" -Value $hiddenFromGal -Force
    $grp | Add-Member -MemberType NoteProperty -Name "HiddenFromExchangeClientsEnabled" -Value $hiddenFromOutlook -Force
    $grp | Add-Member -MemberType NoteProperty -Name "AccessType" -Value $accessType -Force
    $grp | Add-Member -MemberType NoteProperty -Name "WhenCreated" -Value $whenCreated -Force
    
    # EmailAddresses (ArrayList)
    $addrList = [System.Collections.ArrayList]::new()
    if ($liveGroup -and $liveGroup.EmailAddresses) {
        foreach ($addr in $liveGroup.EmailAddresses) { $addrList.Add($addr.ToString()) | Out-Null }
    } else {
        $addrList.Add("SMTP:$email") | Out-Null
        if ($alias) { $addrList.Add("smtp:$alias@contoso.com") | Out-Null }
    }
    $grp | Add-Member -MemberType NoteProperty -Name "EmailAddresses" -Value $addrList -Force
    
    # AcceptMessagesOnlyFromList & RejectMessagesFromList (ArrayList)
    $acceptList = [System.Collections.ArrayList]::new()
    if ($null -ne $acceptMessagesOnlyFrom) {
        foreach ($item in $acceptMessagesOnlyFrom) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $acceptMessagesOnlyFromDLMembers) {
        foreach ($item in $acceptMessagesOnlyFromDLMembers) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    $grp | Add-Member -MemberType NoteProperty -Name "AcceptMessagesOnlyFromList" -Value $acceptList -Force

    $rejectList = [System.Collections.ArrayList]::new()
    if ($null -ne $rejectMessagesFrom) {
        foreach ($item in $rejectMessagesFrom) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $rejectMessagesFromDLMembers) {
        foreach ($item in $rejectMessagesFromDLMembers) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    $grp | Add-Member -MemberType NoteProperty -Name "RejectMessagesFromList" -Value $rejectList -Force
    
    $grp | Add-Member -MemberType NoteProperty -Name "SendAsPermission" -Value $sendAsPermission -Force
    $grp | Add-Member -MemberType NoteProperty -Name "SendOnBehalfPermission" -Value $sendOnBehalfPermission -Force
    
    if ($ShowProgress) {
        Show-ProgressBox "Loading Group Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}

