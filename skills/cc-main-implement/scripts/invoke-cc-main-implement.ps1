param(
    [Parameter(Mandatory = $true)]
    [string]$UserRequest,

    [string]$WorkingDirectory = (Get-Location).Path,

    [string[]]$ContextPaths = @(),

    [ValidateSet("medium", "high-risk")]
    [string]$Tier = "high-risk"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "..\..\_shared\cc-shared.ps1")

Load-ClaudeOAuthToken
Assert-ClaudeAvailable -SkillName "cc-main-implement"

$resolvedContextPaths = @(Resolve-ContextPaths -BaseDirectory $WorkingDirectory -Paths $ContextPaths)
$contextBlock = Format-ContextBlock -ResolvedPaths $resolvedContextPaths
$models = Get-ModelOrderForTier -Role "implementation" -Tier $Tier

$prompt = @"
You are Claude Code acting as the primary implementation worker. Codex is orchestrating this task from outside and will review your work after you finish.

Task tier: $Tier

You should do the majority of the coding work for this task.
Modify files directly in the working directory.
Run focused checks when useful.
Keep the scope tight to the stated request.
Do not do a broad rewrite unless the request genuinely requires it.

Working directory:
$WorkingDirectory

Priority context paths:
$contextBlock

User request:
$UserRequest

Your job:
1. Inspect the relevant code.
2. Implement the requested changes directly.
3. Run focused verification if appropriate.
4. Perform a brief self-review of your changes before returning. Check for missed edge cases, consistency problems, and scope creep.
5. Return a concise report.

Output exactly these sections:
1. Decision - what was implemented and why this approach
2. Changed Files - list of modified or created files
3. Patch Summary - concise description of each change
4. Why This Way - rationale for key design choices
5. Tests - tests added, modified, or suggested
6. Known Risks - remaining risks or limitations
7. Rollback Point - how to revert if needed

Assume Codex will inspect your diff, review your decisions, and apply only short follow-up patches if needed.
"@

$result = Invoke-ClaudeWithFallbacks -Models $models -Prompt $prompt -Directory $WorkingDirectory -Tools "default"

if ($result.ExitCode -ne 0) {
    Write-Error $result.Output
    exit $result.ExitCode
}

$logPath = Write-SkillLog -SkillName "cc-main-implement" -Content $result.Output

Write-Output $result.Output
Write-Output ""
Write-Output ("[cc-main-implement log] " + $logPath)
