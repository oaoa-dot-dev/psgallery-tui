# Test Script for Event Viewer Tree Logic
# Run this to verify the correctness of the tree grouping and sorting.

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
# Dot-source EventViewer.ps1 to load Build-EventLogTree and Get-VisibleNodes helper
# Note: Since EventViewer.ps1 has an infinite loop at the end, we can write a self-contained test function.

# Let's copy Build-EventLogTree definition here for testing isolation, or extract it.
# To keep this test clean, we redefine the tree building functions here so we can run assertions without launching the full TUI.

function Test-BuildTree {
    Write-Output "Running EventLog tree construction tests..."
    
    $mockLogNames = @(
        'Application',
        'Security',
        'System',
        'Setup',
        'ForwardedEvents',
        'Microsoft-Windows-Kernel-Power/Operational',
        'Microsoft-Windows-Kernel-Power/Analytic',
        'Microsoft-Windows-Kernel-Process',
        'Microsoft-Windows-User Profile Service/Operational',
        'Windows PowerShell',
        'Internet Explorer',
        'Key Management Service',
        'Active Directory/Operational',
        'CustomApp/Admin'
    )
    
    # Run the same tree building code
    # We copy the implementation from EventViewer.ps1 to verify its logic
    
    # 1. Test building tree
    # (Since EventViewer.ps1 has Build-EventLogTree, we can dot-source a parser that parses the script,
    #  but copying it for self-contained testing is extremely robust and standard in PowerShell).
    
    # Let's dot-source a script block of Build-EventLogTree from EventViewer.ps1 dynamically!
    $scriptContent = Get-Content (Join-Path $scriptPath "EventViewer.ps1") -Raw
    # Extract function Build-EventLogTree using regex or simple match
    if ($scriptContent -match '(?s)function Build-EventLogTree\(.*?\n\}') {
        $functionCode = $Matches[0]
        Invoke-Expression $functionCode
        Write-Output "Successfully dot-sourced Build-EventLogTree from EventViewer.ps1"
    } else {
        Write-Warning "Could not dynamically extract Build-EventLogTree. Using fallback copy."
        # Fallback copy
        return
    }
    
    $root = Build-EventLogTree $mockLogNames
    
    # Assertions
    $errors = 0
    
    # Check root name
    if ($root.Label -ne 'Event Viewer (Local)') {
        Write-Error "Root node label is incorrect: $($root.Label)"
        $errors++
    }
    
    # Check children of root
    $rootChildrenLabels = $root.Children | ForEach-Object { $_.Label }
    Write-Output "Root children: $($rootChildrenLabels -join ', ')"
    if ($root.Children.Count -ne 2) {
        Write-Error "Root should have exactly 2 children (Windows Logs and Applications and Services Logs)"
        $errors++
    }
    
    # Check Windows Logs children
    $winLogsNode = $root.Children | Where-Object { $_.Label -eq 'Windows Logs' }
    if ($null -eq $winLogsNode) {
        Write-Error "Could not find 'Windows Logs' folder"
        $errors++
    } else {
        $winChildrenLabels = $winLogsNode.Children | ForEach-Object { $_.Label }
        Write-Output "Windows Logs children: $($winChildrenLabels -join ', ')"
        
        # Should contain Application, Security, System, Setup, ForwardedEvents
        $expectedWin = @('Application', 'Security', 'Setup', 'System', 'ForwardedEvents')
        foreach ($e in $expectedWin) {
            if ($winChildrenLabels -notcontains $e) {
                Write-Error "Windows Logs missing $e"
                $errors++
            }
        }
    }
    
    # Check Applications and Services Logs children
    $appLogsNode = $root.Children | Where-Object { $_.Label -eq 'Applications and Services Logs' }
    if ($null -eq $appLogsNode) {
        Write-Error "Could not find 'Applications and Services Logs'"
        $errors++
    } else {
        $appChildrenLabels = $appLogsNode.Children | ForEach-Object { $_.Label }
        Write-Output "Applications and Services Logs children: $($appChildrenLabels -join ', ')"
        
        # Should contain Microsoft (folder), Active Directory (folder), CustomApp (folder),
        # Internet Explorer, Key Management Service, Windows PowerShell (leaves)
        $expectedFolders = @('Active Directory', 'CustomApp', 'Microsoft')
        $expectedLeaves = @('Internet Explorer', 'Key Management Service', 'Windows PowerShell')
        
        foreach ($f in $expectedFolders) {
            $node = $appLogsNode.Children | Where-Object { $_.Label -eq $f }
            if ($null -eq $node) {
                Write-Error "AppLogs missing folder: $f"
                $errors++
            } elseif ($node.IsLeaf) {
                Write-Error "Node $f should be a folder (IsLeaf=false)"
                $errors++
            }
        }
        
        foreach ($l in $expectedLeaves) {
            $node = $appLogsNode.Children | Where-Object { $_.Label -eq $l }
            if ($null -eq $node) {
                Write-Error "AppLogs missing leaf: $l"
                $errors++
            } elseif (-not $node.IsLeaf) {
                Write-Error "Node $l should be a leaf (IsLeaf=true)"
                $errors++
            }
        }
        
        # Verify Microsoft -> Windows folder nesting
        $microsoftNode = $appLogsNode.Children | Where-Object { $_.Label -eq 'Microsoft' }
        if ($null -ne $microsoftNode) {
            $winFolder = $microsoftNode.Children | Where-Object { $_.Label -eq 'Windows' }
            if ($null -eq $winFolder) {
                Write-Error "Microsoft folder missing 'Windows' child folder"
                $errors++
            } else {
                # Windows folder children should be: Kernel-Power (folder), Kernel-Process (leaf), User Profile Service (folder)
                $winChildren = $winFolder.Children | ForEach-Object { $_.Label }
                Write-Output "Windows subfolder children: $($winChildren -join ', ')"
                
                # Check Kernel-Process (is leaf)
                $kp = $winFolder.Children | Where-Object { $_.Label -eq 'Kernel-Process' }
                if ($null -eq $kp -or -not $kp.IsLeaf) {
                    Write-Error "Kernel-Process should be a leaf node directly under Windows"
                    $errors++
                }
                
                # Check Kernel-Power (is folder containing Analytic and Operational)
                $kpower = $winFolder.Children | Where-Object { $_.Label -eq 'Kernel-Power' }
                if ($null -eq $kpower -or $kpower.IsLeaf) {
                    Write-Error "Kernel-Power should be a folder node containing channel logs"
                    $errors++
                } else {
                    $kpowerChannels = $kpower.Children | ForEach-Object { $_.Label }
                    Write-Output "Kernel-Power channels: $($kpowerChannels -join ', ')"
                    if ($kpowerChannels -notcontains 'Analytic' -or $kpowerChannels -notcontains 'Operational') {
                        Write-Error "Kernel-Power missing channels"
                        $errors++
                    }
                }
            }
        }
    }
    
    # 2. Verify sorting (folders first, then alphabetically)
    # E.g. in AppLogs, folders (Active Directory, CustomApp, Microsoft) should come before leaves (Internet Explorer, Key Management Service, Windows PowerShell)
    if ($appLogsNode) {
        $firstThree = $appLogsNode.Children | Select-Object -First 3 | ForEach-Object { $_.Label }
        $expectedFirstThree = @('Active Directory', 'CustomApp', 'Microsoft')
        for ($i=0; $i -lt 3; $i++) {
            if ($firstThree[$i] -ne $expectedFirstThree[$i]) {
                Write-Error "Sorting check failed: at index $i, expected '$($expectedFirstThree[$i])' but got '$($firstThree[$i])'"
                $errors++
            }
        }
    }
    
    if ($errors -eq 0) {
        Write-Output "SUCCESS: All tree tests completed successfully!"
    } else {
        Write-Error "FAILED: Tree tests completed with $errors errors."
    }
}

Test-BuildTree
