[CmdletBinding()]
param()

$apiKey = [System.Environment]::GetEnvironmentVariable("GEMINI_API_KEY", "User")
if ([string]::IsNullOrWhiteSpace($apiKey)) {
    Write-Host "Error: GEMINI_API_KEY environment variable is not set." -ForegroundColor Red
    Write-Host "Please run setup.ps1 to configure your key."
    Pause
    exit
}

$url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey"
$headers = @{
    "Content-Type" = "application/json"
}

function Test-IsTextFile {
    param([string]$Path)
    if (-not (Test-Path $Path -PathType Leaf)) { return $false }
    $bytes = Get-Content -Path $Path -Encoding Byte -TotalCount 1024 -ErrorAction SilentlyContinue
    if ($null -eq $bytes) { return $true } # Empty file is text
    return ($bytes -notcontains 0x00)
}

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "       AI PowerShell Interpreter Ready       " -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "Working Directory: $((Get-Location).Path)" -ForegroundColor Yellow
Write-Host "Type 'exit' or 'quit' to close."
Write-Host "Use @filename to safely include a text file."
Write-Host "End your prompt with '?' for Chat Mode."
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "Available Text Files (Suggestions):" -ForegroundColor Green
$textFiles = Get-ChildItem -File | Where-Object { Test-IsTextFile $_.FullName }
if ($textFiles) {
    $textFiles | Select-Object Name, @{Name="Size(KB)";Expression={[math]::Round($_.Length/1KB, 2)}} | Format-Table -AutoSize | Out-String | Write-Host -ForegroundColor DarkGray
} else {
    Write-Host "  (No text files found in this directory)`n" -ForegroundColor DarkGray
}
Write-Host "=============================================" -ForegroundColor Cyan

while ($true) {
    Write-Host ""
    $prompt = Read-Host "AI Prompt > "
    
    if ($prompt -match "^(exit|quit)$") {
        break
    }
    
    if ([string]::IsNullOrWhiteSpace($prompt)) {
        continue
    }

    $isChatMode = $prompt.Trim().EndsWith("?")
    $finalPromptText = $prompt

    # Parse @filename syntax
    $matches = [regex]::Matches($prompt, '@([^\s"''?]+)|@"([^"]+)"|@''([^'']+)''')
    $fileContexts = @()
    $blockExecution = $false

    foreach ($m in $matches) {
        $fileName = $m.Groups[1].Value
        if ([string]::IsNullOrEmpty($fileName)) { $fileName = $m.Groups[2].Value }
        if ([string]::IsNullOrEmpty($fileName)) { $fileName = $m.Groups[3].Value }

        if (Test-Path $fileName -PathType Leaf) {
            if (Test-IsTextFile -Path $fileName) {
                Write-Host "Reading file: $fileName" -ForegroundColor DarkGray
                $content = Get-Content -Path $fileName -Raw
                $fileContexts += "--- FILE: $fileName ---`n$content`n-----------------------"
            } else {
                Write-Host "BLOCKED: '$fileName' appears to be a binary or image file and will NOT be sent." -ForegroundColor Red
                $blockExecution = $true
            }
        } else {
            Write-Host "Warning: File '$fileName' not found." -ForegroundColor Yellow
        }
    }

    if ($blockExecution) {
        Write-Host "Execution terminated to protect your privacy." -ForegroundColor Red
        continue
    }

    if ($fileContexts.Count -gt 0) {
        $finalPromptText = "User Request: $prompt`n`nAttached Files:`n" + ($fileContexts -join "`n`n")
    }

    if ($isChatMode) {
        $systemInstruction = @"
You are an intelligent AI assistant in a PowerShell environment.
The user is in directory: $((Get-Location).Path)
Provide a helpful, conversational response. You can use markdown. Do not assume they want a PowerShell script unless explicitly asked.
"@
    } else {
        $systemInstruction = @"
You are a PowerShell command generator.
The user wants to perform a task in their current working directory: $((Get-Location).Path)
Provide ONLY the raw PowerShell script to achieve this task.
Do NOT use markdown code blocks like ```powershell.
Do NOT provide explanations.
Just the raw script text.
"@
    }

    $body = @{
        system_instruction = @{ parts = @(@{ text = $systemInstruction }) }
        contents = @( @{ parts = @( @{ text = $finalPromptText } ) } )
        tools = @( @{ googleSearch = @{} } )
        generationConfig = @{ temperature = 0.3 }
    }

    $jsonBody = $body | ConvertTo-Json -Depth 10 -Compress
    
    Write-Host "Thinking..." -ForegroundColor DarkGray
    $maxRetries = 3
    $retryCount = 0
    $success = $false
    $response = $null

    while (-not $success -and $retryCount -lt $maxRetries) {
        try {
            $response = Invoke-RestMethod -Uri $url -Method Post -Headers $headers -Body $jsonBody -ErrorAction Stop
            $success = $true
        } catch {
            $statusCode = $_.Exception.Response.StatusCode
            if ($statusCode -eq 503 -or $statusCode -match "ServiceUnavailable") {
                $retryCount++
                Write-Host "Service Unavailable (503). Retrying ($retryCount/$maxRetries)..." -ForegroundColor Yellow
                Start-Sleep -Seconds 2
            } else {
                Write-Host "Error calling Gemini API: $_" -ForegroundColor Red
                if ($_.ErrorDetails) {
                    Write-Host $_.ErrorDetails.Message -ForegroundColor Red
                }
                break
            }
        }
    }

    if ($success) {
        $textContent = $response.candidates[0].content.parts[0].text.Trim()

        if ($isChatMode) {
            Write-Host "`nAI Assistant:" -ForegroundColor Green
            Write-Host "---------------------------------------------"
            Write-Host $textContent -ForegroundColor White
            Write-Host "---------------------------------------------"
        } else {
            # Sometimes models still output markdown despite instructions. Clean it up just in case.
            $scriptContent = $textContent -replace '^```(?:powershell|ps1)?\s*', '' -replace '\s*```$', ''
            
            Write-Host "`nGenerated Script:" -ForegroundColor Green
            Write-Host "---------------------------------------------"
            Write-Host $scriptContent -ForegroundColor White
            Write-Host "---------------------------------------------"
            
            $confirm = Read-Host "Execute this script? (y/n)"
            if ($confirm -match "^y(es)?$") {
                Write-Host "Executing..." -ForegroundColor Yellow
                try {
                    Invoke-Expression $scriptContent
                } catch {
                    Write-Host "Error during execution: $_" -ForegroundColor Red
                }
            } else {
                Write-Host "Execution aborted." -ForegroundColor DarkGray
            }
        }
    }
}
