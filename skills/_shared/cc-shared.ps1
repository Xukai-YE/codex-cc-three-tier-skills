# Shared helper functions for Codex/Claude orchestration skills.
# Source this file from bridge scripts via:
#   . "$PSScriptRoot\..\..\_shared\cc-shared.ps1"

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$OpusFirstModels = @("claude-opus-4-6", "claude-sonnet-4-6", "opus", "sonnet")
$SonnetFirstModels = @("claude-sonnet-4-6", "claude-opus-4-6", "sonnet", "opus")

function Load-ClaudeOAuthToken {
    if (-not [string]::IsNullOrWhiteSpace($env:CLAUDE_CODE_OAUTH_TOKEN)) {
        return
    }

    $tokenFile = Join-Path $env:USERPROFILE ".claude\.oauth_token"
    if (Test-Path $tokenFile) {
        $env:CLAUDE_CODE_OAUTH_TOKEN = (Get-Content -Path $tokenFile -Raw).Trim()
    }
}

function Resolve-ContextPaths {
    param(
        [string]$BaseDirectory,
        [string[]]$Paths
    )

    $resolved = @()
    foreach ($path in $Paths) {
        if ([string]::IsNullOrWhiteSpace($path)) {
            continue
        }

        $candidate = $path
        if (-not [System.IO.Path]::IsPathRooted($candidate)) {
            $candidate = Join-Path $BaseDirectory $candidate
        }

        if (Test-Path $candidate) {
            $resolved += (Resolve-Path $candidate).Path
        }
    }

    return $resolved
}

function Get-CommonPlanFiles {
    param([string]$BaseDirectory)

    $candidates = @(
        "task_plan.md",
        "progress.md",
        "findings.md",
        "IMPLEMENTATION_PLAN.md",
        "PLAN.md",
        "plan.md"
    )

    $found = @()
    foreach ($candidate in $candidates) {
        $path = Join-Path $BaseDirectory $candidate
        if (Test-Path $path) {
            $found += (Resolve-Path $path).Path
        }
    }

    return $found
}

function Get-ModelOrderForTier {
    param(
        [ValidateSet("analysis", "implementation", "review")]
        [string]$Role,

        [ValidateSet("medium", "high-risk")]
        [string]$Tier = "high-risk"
    )

    switch ($Role) {
        "analysis" { return $OpusFirstModels }
        "implementation" {
            if ($Tier -eq "medium") {
                return $SonnetFirstModels
            }

            return $OpusFirstModels
        }
        "review" {
            if ($Tier -eq "medium") {
                return $SonnetFirstModels
            }

            return $OpusFirstModels
        }
    }
}

function Invoke-Claude {
    param(
        [string]$Model,
        [string]$Prompt,
        [string]$Directory,
        [string]$Tools = "Read,Grep,Glob,Bash"
    )

    $cliArgs = @(
        "--print",
        "--model", $Model,
        "--permission-mode", "bypassPermissions",
        "--tools", $Tools,
        "--add-dir", $Directory
    )

    $output = $Prompt | & claude @cliArgs 2>&1
    return @{
        ExitCode = $LASTEXITCODE
        Output = ($output -join [Environment]::NewLine)
    }
}

function Invoke-ClaudeWithFallbacks {
    param(
        [string[]]$Models,
        [string]$Prompt,
        [string]$Directory,
        [string]$Tools = "Read,Grep,Glob,Bash"
    )

    $lastResult = $null
    foreach ($model in $Models) {
        if ([string]::IsNullOrWhiteSpace($model)) {
            continue
        }

        $result = Invoke-Claude -Model $model -Prompt $Prompt -Directory $Directory -Tools $Tools
        if ($result.ExitCode -eq 0) {
            return $result
        }

        $lastResult = $result

        $shouldContinue =
            $result.Output -match "(?i)model" -or
            $result.Output -match "(?i)not found" -or
            $result.Output -match "(?i)invalid" -or
            $result.Output -match "(?i)unsupported"

        if (-not $shouldContinue) {
            return $result
        }
    }

    return $lastResult
}

function Assert-ClaudeAvailable {
    param([string]$SkillName)

    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        Write-Error "Claude Code CLI not found in PATH."
        exit 1
    }

    $authStatus = & claude auth status 2>&1
    if ($LASTEXITCODE -ne 0 -or ($authStatus -join "`n") -match "Not logged in") {
        Write-Error "Claude Code is not authenticated. Run 'claude auth login' once before using $SkillName."
        exit 2
    }
}

function Format-ContextBlock {
    param([string[]]$ResolvedPaths)

    if ($ResolvedPaths.Count -gt 0) {
        return ($ResolvedPaths | ForEach-Object { "- $_" }) -join [Environment]::NewLine
    }

    return "- (none provided)"
}

function Write-SkillLog {
    param(
        [string]$SkillName,
        [string]$Content,
        [string]$Suffix = ""
    )

    $logDir = Join-Path $env:USERPROFILE ".codex\logs\$SkillName"
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $fileName = if ([string]::IsNullOrWhiteSpace($Suffix)) {
        "$SkillName-$timestamp.txt"
    } else {
        "$SkillName-$Suffix-$timestamp.txt"
    }
    $logPath = Join-Path $logDir $fileName
    $Content | Set-Content -Path $logPath -Encoding ASCII

    return $logPath
}
