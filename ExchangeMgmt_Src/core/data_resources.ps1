# core/data_resources.ps1
function Get-ResourceList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Mailbox -ResultSize 1000 -Filter ...") | Out-Null
    try {
        if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            $mailboxes = Get-Mailbox -ResultSize 1000 -Filter "RecipientTypeDetails -eq 'RoomMailbox' -or RecipientTypeDetails -eq 'EquipmentMailbox'" -ErrorAction Stop
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $mailboxes) {
                if ($mailboxes -is [System.Array]) {
                    $list.AddRange($mailboxes)
                } else {
                    $list.Add($mailboxes) | Out-Null
                }
            }
            foreach ($item in $list) {
                if ($null -eq $item.ResourceType) {
                    $typeStr = "Room"
                    $rtd = if ($null -ne $item.RecipientTypeDetails) { $item.RecipientTypeDetails.ToString() } else { "" }
                    if ($rtd -match "Equipment") { $typeStr = "Equipment" }
                    $item | Add-Member -MemberType NoteProperty -Name "ResourceType" -Value $typeStr -Force
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 5 dummy resources.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="Main Conference Room"; PrimarySmtpAddress="room101@contoso.com"; RecipientTypeDetails="RoomMailbox"; ResourceType="Room" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Executive Boardroom"; PrimarySmtpAddress="boardroom@contoso.com"; RecipientTypeDetails="RoomMailbox"; ResourceType="Room" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="HQ Training Center"; PrimarySmtpAddress="training@contoso.com"; RecipientTypeDetails="RoomMailbox"; ResourceType="Room" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="AV Projector Kit A"; PrimarySmtpAddress="proj_a@contoso.com"; RecipientTypeDetails="EquipmentMailbox"; ResourceType="Equipment" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="HQ Shuttle Van"; PrimarySmtpAddress="shuttle@contoso.com"; RecipientTypeDetails="EquipmentMailbox"; ResourceType="Equipment" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error querying resources: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$resourceCols = @(
    @{ Label = "Resource Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Resource Type"; Prop = "ResourceType"; Align = "Left"; Width = 15 }
)

function Initialize-ResourceInfo {
    param(
        $res,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25
    )
    if ($null -eq $res) { return }
    
    $steps = [System.Collections.ArrayList]@(
        "Querying Resource properties..."
        "Retrieving Calendar processing settings..."
        "Loading Resource delegates list..."
        "Checking delegation permissions..."
    )
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Resource Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    $desc = "Manage resource settings for $($res.DisplayName)"
    $alias = if ($res.Alias) { $res.Alias } else { ($res.PrimarySmtpAddress -split '@')[0] }
    $capacity = 10
    
    $autoProcessing = "AutoAccept"
    $bookingWindow = 180
    $maxDuration = 1440
    $delegates = [System.Collections.ArrayList]@("admin@contoso.com")
    
    $sendAsList = [System.Collections.ArrayList]@()
    $sendOnBehalfList = [System.Collections.ArrayList]@()
    $fullAccessList = [System.Collections.ArrayList]@()
    
    $email = $res.PrimarySmtpAddress

    $department = "Facilities"
    $company = "Contoso Corp"
    $abp = "Default Address Book Policy"
    $hiddenFromGal = $false
    
    $isWheelChairAccessible = $true
    $tags = "av, conference"
    $audioDeviceName = "Jabra Speak 810"
    $displayDeviceName = "Samsung 75-inch TV"
    $videoDeviceName = "Logitech MeetUp"
    
    $office = "Room 101"
    $phone = "+1 (555) 019-2831"
    $street = "123 Corporate Blvd"
    $city = "Redmond"
    $state = "WA"
    $zip = "98052"
    $country = "United States"
    $notes = "Equipped with video conferencing tools."
    
    $allowRepeatingMeetings = $true
    $scheduleOnlyDuringWorkHours = $false
    $enforceSchedulingHorizon = $true
    $additionalResponse = ""
    $addAdditionalResponse = $false
    
    $mailTip = ""
    $customAttributes = @{}
    for ($idx = 1; $idx -le 15; $idx++) {
        $customAttributes["CustomAttribute$idx"] = ""
    }
    $emailAddresses = [System.Collections.ArrayList]::new()
    
    &$stepProgress 0
    if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-Mailbox -Identity '$email'") | Out-Null
        try {
            $mbx = Get-Mailbox -Identity $email -ErrorAction Stop
            if ($mbx) {
                if ($mbx.Description) { $desc = $mbx.Description }
                if ($mbx.Alias) { $alias = $mbx.Alias }
                if ($null -ne $mbx.ResourceCapacity) { $capacity = $mbx.ResourceCapacity }
                if ($null -ne $mbx.Department) { $department = $mbx.Department }
                if ($null -ne $mbx.Company) { $company = $mbx.Company }
                if ($null -ne $mbx.AddressBookPolicy) { $abp = $mbx.AddressBookPolicy.ToString() }
                if ($null -ne $mbx.HiddenFromAddressListsEnabled) { $hiddenFromGal = $mbx.HiddenFromAddressListsEnabled }
                if ($null -ne $mbx.Office) { $office = $mbx.Office }
                if ($null -ne $mbx.Phone) { $phone = $mbx.Phone }
                if ($null -ne $mbx.StreetAddress) { $street = $mbx.StreetAddress }
                if ($null -ne $mbx.City) { $city = $mbx.City }
                if ($null -ne $mbx.StateOrProvince) { $state = $mbx.StateOrProvince }
                if ($null -ne $mbx.PostalCode) { $zip = $mbx.PostalCode }
                if ($null -ne $mbx.CountryOrRegion) { $country = $mbx.CountryOrRegion }
                if ($null -ne $mbx.Notes) { $notes = $mbx.Notes }
                if ($null -ne $mbx.MailTip -and $mbx.MailTip -ne "") { $mailTip = $mbx.MailTip.ToString() }
                for ($idx = 1; $idx -le 15; $idx++) {
                    $attName = "CustomAttribute$idx"
                    if ($null -ne $mbx.$attName) { $customAttributes[$attName] = $mbx.$attName.ToString() }
                }
                if ($null -ne $mbx.EmailAddresses) {
                    $emailAddresses.Clear()
                    foreach ($ea in $mbx.EmailAddresses) {
                        $emailAddresses.Add($ea.ToString()) | Out-Null
                    }
                }
            }
        } catch {}
    }
    
    # Query Get-Place if available
    if (Get-Command Get-Place -ErrorAction SilentlyContinue) {
        try {
            $place = Get-Place -Identity $email -ErrorAction SilentlyContinue
            if ($place) {
                if ($null -ne $place.IsWheelChairAccessible) { $isWheelChairAccessible = $place.IsWheelChairAccessible }
                if ($null -ne $place.Tags) { $tags = $place.Tags -join ", " }
                if ($null -ne $place.AudioDeviceName) { $audioDeviceName = $place.AudioDeviceName }
                if ($null -ne $place.DisplayDeviceName) { $displayDeviceName = $place.DisplayDeviceName }
                if ($null -ne $place.VideoDeviceName) { $videoDeviceName = $place.VideoDeviceName }
            }
        } catch {}
    }
    
    &$stepProgress 1
    if (Get-Command Get-CalendarProcessing -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-CalendarProcessing -Identity '$email'") | Out-Null
        try {
            $cp = Get-CalendarProcessing -Identity $email -ErrorAction Stop
            if ($cp) {
                if ($cp.AutomateProcessing) { $autoProcessing = $cp.AutomateProcessing.ToString() }
                if ($cp.BookingWindowInDays) { $bookingWindow = $cp.BookingWindowInDays }
                if ($cp.MaximumDurationInMinutes) { $maxDuration = $cp.MaximumDurationInMinutes }
                if ($null -ne $cp.AllowRepeatingMeetings) { $allowRepeatingMeetings = $cp.AllowRepeatingMeetings }
                if ($null -ne $cp.ScheduleOnlyDuringWorkHours) { $scheduleOnlyDuringWorkHours = $cp.ScheduleOnlyDuringWorkHours }
                if ($null -ne $cp.EnforceSchedulingHorizon) { $enforceSchedulingHorizon = $cp.EnforceSchedulingHorizon }
                if ($null -ne $cp.AdditionalResponse) { $additionalResponse = $cp.AdditionalResponse }
                if ($null -ne $cp.AddAdditionalResponse) { $addAdditionalResponse = $cp.AddAdditionalResponse }
            }
        } catch {}
    }
    
    &$stepProgress 2
    if (Get-Command Get-CalendarProcessing -ErrorAction SilentlyContinue) {
        try {
            $cp = Get-CalendarProcessing -Identity $email -ErrorAction Stop
            if ($cp -and $cp.ResourceDelegates) {
                $delegates.Clear()
                foreach ($d in $cp.ResourceDelegates) {
                    $delegates.Add((Get-FriendlyGroupMemberName $d)) | Out-Null
                }
            }
        } catch {}
    }
    
    &$stepProgress 3
    # Delegation check
    if (Get-Command Get-RecipientPermission -ErrorAction SilentlyContinue) {
        try {
            $perms = Get-RecipientPermission -Identity $email -ErrorAction SilentlyContinue
            foreach ($p in $perms) {
                if ($p.Trustee -and $p.Trustee -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM') {
                    $sendAsList.Add($p.Trustee.ToString()) | Out-Null
                }
            }
        } catch {}
    }
    if (Get-Command Get-MailboxPermission -ErrorAction SilentlyContinue) {
        try {
            $perms = Get-MailboxPermission -Identity $email -ErrorAction SilentlyContinue
            foreach ($p in $perms) {
                if ($p.User -and $p.User -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM' -and -not $p.IsInherited) {
                    $fullAccessList.Add($p.User.ToString()) | Out-Null
                }
            }
        } catch {}
    }
    if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
        try {
            $mbx = Get-Mailbox -Identity $email -ErrorAction SilentlyContinue
            if ($mbx -and $mbx.GrantSendOnBehalfTo) {
                foreach ($u in $mbx.GrantSendOnBehalfTo) {
                    $sendOnBehalfList.Add($u.ToString()) | Out-Null
                }
            }
        } catch {}
    }
    
    # Expose fields
    $res | Add-Member -MemberType NoteProperty -Name "Description" -Value $desc -Force
    $res | Add-Member -MemberType NoteProperty -Name "Alias" -Value $alias -Force
    $res | Add-Member -MemberType NoteProperty -Name "Capacity" -Value $capacity -Force
    $res | Add-Member -MemberType NoteProperty -Name "AutomateProcessing" -Value $autoProcessing -Force
    $res | Add-Member -MemberType NoteProperty -Name "BookingWindowInDays" -Value $bookingWindow -Force
    $res | Add-Member -MemberType NoteProperty -Name "MaximumDurationInMinutes" -Value $maxDuration -Force
    $res | Add-Member -MemberType NoteProperty -Name "ResourceDelegates" -Value $delegates -Force
    $res | Add-Member -MemberType NoteProperty -Name "SendAsPermission" -Value $sendAsList -Force
    $res | Add-Member -MemberType NoteProperty -Name "SendOnBehalfPermission" -Value $sendOnBehalfList -Force
    $res | Add-Member -MemberType NoteProperty -Name "FullAccessPermission" -Value $fullAccessList -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "Department" -Value $department -Force
    $res | Add-Member -MemberType NoteProperty -Name "Company" -Value $company -Force
    $res | Add-Member -MemberType NoteProperty -Name "AddressBookPolicy" -Value $abp -Force
    $res | Add-Member -MemberType NoteProperty -Name "HiddenFromAddressListsEnabled" -Value $hiddenFromGal -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "IsWheelChairAccessible" -Value $isWheelChairAccessible -Force
    $res | Add-Member -MemberType NoteProperty -Name "Tags" -Value $tags -Force
    $res | Add-Member -MemberType NoteProperty -Name "AudioDeviceName" -Value $audioDeviceName -Force
    $res | Add-Member -MemberType NoteProperty -Name "DisplayDeviceName" -Value $displayDeviceName -Force
    $res | Add-Member -MemberType NoteProperty -Name "VideoDeviceName" -Value $videoDeviceName -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "Office" -Value $office -Force
    $res | Add-Member -MemberType NoteProperty -Name "Phone" -Value $phone -Force
    $res | Add-Member -MemberType NoteProperty -Name "StreetAddress" -Value $street -Force
    $res | Add-Member -MemberType NoteProperty -Name "City" -Value $city -Force
    $res | Add-Member -MemberType NoteProperty -Name "StateOrProvince" -Value $state -Force
    $res | Add-Member -MemberType NoteProperty -Name "PostalCode" -Value $zip -Force
    $res | Add-Member -MemberType NoteProperty -Name "CountryOrRegion" -Value $country -Force
    $res | Add-Member -MemberType NoteProperty -Name "Notes" -Value $notes -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "AllowRepeatingMeetings" -Value $allowRepeatingMeetings -Force
    $res | Add-Member -MemberType NoteProperty -Name "ScheduleOnlyDuringWorkHours" -Value $scheduleOnlyDuringWorkHours -Force
    $res | Add-Member -MemberType NoteProperty -Name "EnforceSchedulingHorizon" -Value $enforceSchedulingHorizon -Force
    $res | Add-Member -MemberType NoteProperty -Name "AdditionalResponse" -Value $additionalResponse -Force
    $res | Add-Member -MemberType NoteProperty -Name "AddAdditionalResponse" -Value $addAdditionalResponse -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "MailTip" -Value $mailTip -Force
    for ($idx = 1; $idx -le 15; $idx++) {
        $attName = "CustomAttribute$idx"
        $res | Add-Member -MemberType NoteProperty -Name $attName -Value $customAttributes[$attName] -Force
    }
    $res | Add-Member -MemberType NoteProperty -Name "EmailAddresses" -Value $emailAddresses -Force
    
    if ($ShowProgress) {
        Show-ProgressBox "Loading Resource Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}
