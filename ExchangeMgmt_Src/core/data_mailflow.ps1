# core/data_mailflow.ps1

function Get-MessageTraceList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-MessageTrace -StartDate (Get-Date).AddDays(-2) -EndDate (Get-Date)") | Out-Null
    try {
        if (Get-Command Get-MessageTrace -ErrorAction SilentlyContinue) {
            $list = Get-MessageTrace -StartDate (Get-Date).AddDays(-2) -EndDate (Get-Date) -ResultSize 1000 -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ SenderAddress="admin@contoso.com"; RecipientAddress="external@gmail.com"; Subject="Urgent: Outstanding Invoice"; Status="Delivered"; Received="18/06/2026 10:15 am"; Size="24 KB"; ClientIP="192.168.1.50"; MessageId="<msg101@contoso.com>" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ SenderAddress="spammer@badsite.net"; RecipientAddress="ceo@contoso.com"; Subject="Inheritance funds transfer"; Status="FilteredAsSpam"; Received="18/06/2026 09:30 am"; Size="150 KB"; ClientIP="45.67.89.10"; MessageId="<spam_abc@badsite.net>" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ SenderAddress="hr@contoso.com"; RecipientAddress="candidate@indeed.com"; Subject="Offer Letter"; Status="Expanded"; Received="17/06/2026 04:45 pm"; Size="45 KB"; ClientIP="192.168.1.12"; MessageId="<offer999@contoso.com>" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ SenderAddress="user@contoso.com"; RecipientAddress="support@contoso.com"; Subject="Outlook Freezes"; Status="Failed"; Received="17/06/2026 11:20 am"; Size="12 KB"; ClientIP="10.0.4.15"; MessageId="<ticket_55@contoso.com>" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error message trace: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-RulesList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-TransportRule") | Out-Null
    try {
        if (Get-Command Get-TransportRule -ErrorAction SilentlyContinue) {
            $list = Get-TransportRule -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Encrypt Sensitive Financial Emails"; Priority=0; State="Enabled"; Description="If Subject contains 'wire' or 'financial', redirect to secure encryption portal" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Block Executable Attachments"; Priority=1; State="Enabled"; Description="If attachment extension matches exe, bat, cmd, reject message with explanation" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Append Disclaimer to External Mail"; Priority=2; State="Disabled"; Description="If sender is external, append warning banner to message top" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error transport rules: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-RemoteDomainsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-RemoteDomain") | Out-Null
    try {
        if (Get-Command Get-RemoteDomain -ErrorAction SilentlyContinue) {
            $list = Get-RemoteDomain -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Default"; DomainName="*"; AllowedOOFType="External"; AutoReplyEnabled=$true; AutoForwardEnabled=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Partner Contoso"; DomainName="contoso.com"; AllowedOOFType="InternalLegacy"; AutoReplyEnabled=$true; AutoForwardEnabled=$false }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error remote domains: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-AcceptedDomainsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-AcceptedDomain") | Out-Null
    try {
        if (Get-Command Get-AcceptedDomain -ErrorAction SilentlyContinue) {
            $list = Get-AcceptedDomain -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="contoso.com"; DomainName="contoso.com"; DomainType="Authoritative"; IsDefault=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="contoso.mail.onmicrosoft.com"; DomainName="contoso.mail.onmicrosoft.com"; DomainType="Authoritative"; IsDefault=$false }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error accepted domains: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-ConnectorsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-InboundConnector / Get-OutboundConnector") | Out-Null
    try {
        $arr = [System.Collections.ArrayList]::new()
        $hasInbound = Get-Command Get-InboundConnector -ErrorAction SilentlyContinue
        $hasOutbound = Get-Command Get-OutboundConnector -ErrorAction SilentlyContinue
        if ($hasInbound -or $hasOutbound) {
            if ($hasInbound) {
                $in = Get-InboundConnector -ErrorAction SilentlyContinue
                if ($in) {
                    foreach ($item in $in) {
                        $item | Add-Member -MemberType NoteProperty -Name "ConnectorType" -Value "Inbound" -Force
                        $item | Add-Member -MemberType NoteProperty -Name "EnabledStatus" -Value ($item.Enabled -eq $true) -Force
                        $arr.Add($item) | Out-Null
                    }
                }
            }
            if ($hasOutbound) {
                $out = Get-OutboundConnector -ErrorAction SilentlyContinue
                if ($out) {
                    foreach ($item in $out) {
                        $item | Add-Member -MemberType NoteProperty -Name "ConnectorType" -Value "Outbound" -Force
                        $item | Add-Member -MemberType NoteProperty -Name "EnabledStatus" -Value ($item.Enabled -eq $true) -Force
                        $arr.Add($item) | Out-Null
                    }
                }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Inbound from Office 365"; ConnectorType="Inbound"; Enabled=$true; EnabledStatus=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Outbound to SmartHost Partner"; ConnectorType="Outbound"; Enabled=$true; EnabledStatus=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Outbound Secure TLS Tunnel"; ConnectorType="Outbound"; Enabled=$false; EnabledStatus=$false }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error connectors: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-HighVolumeEmailList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-HighVolumeEmail") | Out-Null
    try {
        if (Get-Command Get-HighVolumeEmail -ErrorAction SilentlyContinue) {
            $list = Get-HighVolumeEmail -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Marketing Campaign App"; PrimarySmtpAddress="marketing-app@contoso.com"; DailySendLimit=100000; Enabled=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="ServiceDesk Alerts"; PrimarySmtpAddress="ticket-system@contoso.com"; DailySendLimit=25000; Enabled=$true }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error HVE: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-AlertsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-SecurityComplianceAlert") | Out-Null
    try {
        if (Get-Command Get-SecurityComplianceAlert -ErrorAction SilentlyContinue) {
            $list = Get-SecurityComplianceAlert -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Unusual Volume of Deleted Mails"; Severity="High"; Category="InformationGovernance"; Status="Active"; CreationTime="18/06/2026 12:00 pm"; Details="User 'adelev@contoso.com' deleted 500 mail items in 2 minutes." }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Phishing Email Detected"; Severity="Medium"; Category="ThreatManagement"; Status="Active"; CreationTime="18/06/2026 10:10 am"; Details="Suspicious URL detected in mail from 'noreply@paypal-secure-check.net'." }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Suspicious Inbox Forwarding Rule"; Severity="High"; Category="ThreatManagement"; Status="Resolved"; CreationTime="15/06/2026 08:30 am"; Details="User 'jonis@contoso.com' created an auto-forwarding rule to external address." }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error alerts: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-AlertPoliciesList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-AlertPolicy") | Out-Null
    try {
        if (Get-Command Get-AlertPolicy -ErrorAction SilentlyContinue) {
            $list = Get-AlertPolicy -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Unusual volume of file deletion"; Severity="High"; Category="InformationGovernance"; Status="Enabled" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Phishing email detected"; Severity="Medium"; Category="ThreatManagement"; Status="Enabled" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Elevation of privilege"; Severity="High"; Category="AccessManagement"; Status="Enabled" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error alert policies: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

# --- Column definitions for Mail flow ---
$messageTraceCols = @(
    @{ Label = "Sender"; Prop = "SenderAddress"; Align = "Left"; Width = 30 }
    @{ Label = "Recipient"; Prop = "RecipientAddress"; Align = "Left"; Width = 30 }
    @{ Label = "Subject"; Prop = "Subject"; Align = "Left"; Width = 40 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 15 }
    @{ Label = "Received Date"; Prop = "Received"; Align = "Left"; Width = 20 }
)

$rulesCols = @(
    @{ Label = "Rule Name"; Prop = "Name"; Align = "Left"; Width = 50 }
    @{ Label = "Priority"; Prop = "Priority"; Align = "Left"; Width = 10 }
    @{ Label = "State"; Prop = "State"; Align = "Left"; Width = 12 }
)

$remoteDomainCols = @(
    @{ Label = "Name"; Prop = "Name"; Align = "Left"; Width = 30 }
    @{ Label = "Domain Name"; Prop = "DomainName"; Align = "Left"; Width = 35 }
    @{ Label = "OOF Message Type"; Prop = "AllowedOOFType"; Align = "Left"; Width = 20 }
)

$acceptedDomainCols = @(
    @{ Label = "Name"; Prop = "Name"; Align = "Left"; Width = 35 }
    @{ Label = "Domain Name"; Prop = "DomainName"; Align = "Left"; Width = 35 }
    @{ Label = "Domain Type"; Prop = "DomainType"; Align = "Left"; Width = 20 }
    @{ Label = "Default"; Prop = "IsDefault"; Align = "Left"; Width = 10 }
)

$connectorCols = @(
    @{ Label = "Connector Name"; Prop = "Name"; Align = "Left"; Width = 40 }
    @{ Label = "Connector Type"; Prop = "ConnectorType"; Align = "Left"; Width = 20 }
    @{ Label = "Enabled"; Prop = "EnabledStatus"; Align = "Left"; Width = 10 }
)

$hveCols = @(
    @{ Label = "Name"; Prop = "Name"; Align = "Left"; Width = 30 }
    @{ Label = "Primary SMTP Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 40 }
    @{ Label = "Daily Send Limit"; Prop = "DailySendLimit"; Align = "Left"; Width = 20 }
    @{ Label = "Enabled"; Prop = "Enabled"; Align = "Left"; Width = 10 }
)

$alertCols = @(
    @{ Label = "Alert Name"; Prop = "Name"; Align = "Left"; Width = 40 }
    @{ Label = "Severity"; Prop = "Severity"; Align = "Left"; Width = 12 }
    @{ Label = "Category"; Prop = "Category"; Align = "Left"; Width = 25 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }
    @{ Label = "Creation Time"; Prop = "CreationTime"; Align = "Left"; Width = 22 }
)

$alertPolicyCols = @(
    @{ Label = "Policy Name"; Prop = "Name"; Align = "Left"; Width = 40 }
    @{ Label = "Severity"; Prop = "Severity"; Align = "Left"; Width = 12 }
    @{ Label = "Category"; Prop = "Category"; Align = "Left"; Width = 25 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }
)
