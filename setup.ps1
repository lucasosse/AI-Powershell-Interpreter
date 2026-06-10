[CmdletBinding()]
param(
    [string]$ApiKey = "YOUR_API_KEY_HERE"
)

# 1. Set Environment Variable
Write-Host "Setting GEMINI_API_KEY environment variable..." -ForegroundColor Cyan
[System.Environment]::SetEnvironmentVariable("GEMINI_API_KEY", $ApiKey, "User")

# 2. Add Registry Keys for Context Menu
$scriptPath = "C:\_Personal\AI-Powershell-Interpreter\ai_interactive.ps1"

Write-Host "Adding right-click context menu entries..." -ForegroundColor Cyan

# Context menu for clicking ON a directory
$regPathDir = "HKCU:\Software\Classes\Directory\shell\AIPowerShell"
if (-not (Test-Path $regPathDir)) { New-Item -Path $regPathDir -Force | Out-Null }
Set-ItemProperty -Path $regPathDir -Name "(default)" -Value "Open AI Interpreter Here"
Set-ItemProperty -Path $regPathDir -Name "Icon" -Value "powershell.exe"

$regPathDirCmd = "$regPathDir\command"
if (-not (Test-Path $regPathDirCmd)) { New-Item -Path $regPathDirCmd -Force | Out-Null }
$cmdDir = "powershell.exe -NoExit -ExecutionPolicy Bypass -NoLogo -WindowStyle Normal -Command `"Set-Location '%V'; & '$scriptPath'`""
Set-ItemProperty -Path $regPathDirCmd -Name "(default)" -Value $cmdDir

# Context menu for clicking INSIDE a directory background
$regPathBg = "HKCU:\Software\Classes\Directory\Background\shell\AIPowerShell"
if (-not (Test-Path $regPathBg)) { New-Item -Path $regPathBg -Force | Out-Null }
Set-ItemProperty -Path $regPathBg -Name "(default)" -Value "Open AI Interpreter Here"
Set-ItemProperty -Path $regPathBg -Name "Icon" -Value "powershell.exe"

$regPathBgCmd = "$regPathBg\command"
if (-not (Test-Path $regPathBgCmd)) { New-Item -Path $regPathBgCmd -Force | Out-Null }
$cmdBg = "powershell.exe -NoExit -ExecutionPolicy Bypass -NoLogo -WindowStyle Normal -Command `"Set-Location '%V'; & '$scriptPath'`""
Set-ItemProperty -Path $regPathBgCmd -Name "(default)" -Value $cmdBg

Write-Host "Setup complete!" -ForegroundColor Green
Write-Host "You can now right-click any folder or inside a folder to open the AI Interpreter."
