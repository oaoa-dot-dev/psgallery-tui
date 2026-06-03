# AboutDialog.ps1
# Shows About information and a disclaimer popup on startup.
# Requires TuiLibrary.psm1 to be loaded in scope.

function Show-AboutDialog {
    $width = 80
    try { $width = [Console]::WindowWidth } catch {}
    if ($width -le 0) { $width = 80 }
    
    $height = 25
    try { $height = [Console]::WindowHeight } catch {}
    if ($height -le 0) { $height = 25 }
    
    $boxW = 74
    $boxH = 20
    $boxX = [int](($width - $boxW) / 2)
    if ($boxX -lt 0) { $boxX = 0 }
    $boxY = [int](($height - $boxH) / 2)
    if ($boxY -lt 1) { $boxY = 1 }
    
    # 1. Initialize Console Alternate Buffer
    Initialize-Console
    
    # Enable cursor for input typing
    $ESC = [char]27
    try { [Console]::CursorVisible = $true } catch {}
    [Console]::Write("$ESC[?25h")
    
    $reset = Get-ANSIColor 'Reset'
    
    $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
    $midB = "║" + (" " * ($boxW - 2)) + "║"
    $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
    
    # Draw frame
    Write-At $boxX $boxY $topB 'White'
    for ($i = 1; $i -lt ($boxH - 1); $i++) {
        Write-At $boxX ($boxY + $i) $midB 'White'
    }
    Write-At $boxX ($boxY + $boxH - 1) $botB 'White'
    
    # Title
    $titleText = " ABOUT & DISCLAIMER "
    $titleX = $boxX + [int](($boxW - $titleText.Length) / 2)
    Write-At $titleX $boxY $titleText 'SelectedActive'
    
    # Info Lines
    Write-At ($boxX + 4) ($boxY + 2) "Author:      Robert Harbort" 'White'
    Write-At ($boxX + 4) ($boxY + 3) "Website:     OAOA.DEV" 'White'
    Write-At ($boxX + 4) ($boxY + 4) "GitHub:      https://github.com/oaoa-dot-dev/psgallery-tui" 'White'
    
    Write-At ($boxX + 3) ($boxY + 6) ("─" * ($boxW - 6)) 'Gray'
    
    # Disclaimer Lines
    Write-At ($boxX + 4) ($boxY + 8) "DISCLAIMER:" 'Warning'
    Write-At ($boxX + 4) ($boxY + 9) "This software is provided 'as is', without warranty of any kind,"
    Write-At ($boxX + 4) ($boxY + 10) "express or implied. You are to use this software at your own"
    Write-At ($boxX + 4) ($boxY + 11) "discretion and we are not responsible for any damages or"
    Write-At ($boxX + 4) ($boxY + 12) "liabilities caused by using this application."
    
    Write-At ($boxX + 3) ($boxY + 14) ("─" * ($boxW - 6)) 'Gray'
    
    Write-At ($boxX + 4) ($boxY + 16) "Please type 'agree' and press [Enter] to launch the app:" 'White'
    
    # Show input box field
    $inputW = 20
    $fieldVal = "".PadRight($inputW)
    Write-At ($boxX + 4) ($boxY + 17) "[$fieldVal]" 'Gray'
    
    # Set cursor position inside the brackets for user typing
    Set-Cursor ($boxX + 5) ($boxY + 17)
    
    # Read the user line input
    $userInput = $null
    $isPipeline = $false
    try {
        $isPipeline = [bool](Get-PSCallStack | Where-Object { $_.InvocationInfo -and $_.InvocationInfo.ExpectingInput })
    } catch {}

    if ($isPipeline) {
        try {
            $pipelineInputList = @($input)
            if ($pipelineInputList.Count -gt 0) {
                $userInput = $pipelineInputList[0]
            }
        } catch {
            $userInput = $null
        }
    } elseif ([Console]::IsInputRedirected) {
        try {
            $userInput = [Console]::ReadLine()
        } catch {
            $userInput = $null
        }
    } else {
        try {
            $userInput = Read-Host
        } catch {
            try { $userInput = [Console]::ReadLine() } catch {}
        }
    }
    
    # Hide cursor and restore console alternate buffer
    try { [Console]::CursorVisible = $false } catch {}
    [Console]::Write("$ESC[?25l")
    Restore-Console
    
    # Validate input
    if ([string]::IsNullOrEmpty($userInput) -or $userInput.Trim().ToLower() -ne 'agree') {
        Write-Host "`nAccess denied. You must agree to the disclaimer to run this software.`n" -ForegroundColor Red
        throw [System.Management.Automation.PipelineStoppedException]::new()
    }
}

# Execute About Dialog on startup
Show-AboutDialog




