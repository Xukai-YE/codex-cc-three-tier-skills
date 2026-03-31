param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("Plan", "Checkpoint")]
    [string]$Mode,

    [Parameter(Mandatory = $true)]
    [string]$UserRequest,

    [string]$WorkingDirectory = (Get-Location).Path,

    [string[]]$ContextPaths = @(),

    [string]$BatchSummary = "",

    [ValidateSet("medium", "high-risk")]
    [string]$Tier = "high-risk",

    [ValidateRange(0, 100)]
    [int]$ConsecutiveCleanCheckpointCount = 0
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "..\..\_shared\cc-shared.ps1")

Load-ClaudeOAuthToken
Assert-ClaudeAvailable -SkillName "cc-opus-review-loop"

$resolvedContextPaths = @(Resolve-ContextPaths -BaseDirectory $WorkingDirectory -Paths $ContextPaths)
if ($Mode -eq "Plan" -and $resolvedContextPaths.Count -eq 0) {
    $resolvedContextPaths = @(Get-CommonPlanFiles -BaseDirectory $WorkingDirectory)
}

$contextBlock = Format-ContextBlock -ResolvedPaths $resolvedContextPaths
$models = Get-ModelOrderForTier -Role "review" -Tier $Tier

$batchBlock = if ([string]::IsNullOrWhiteSpace($BatchSummary)) {
    "- (none provided)"
} else {
    $BatchSummary
}

$modeInstructions = switch ($Mode) {
    "Plan" {
@"
You are Claude Code reviewing a Codex-produced implementation plan before major coding begins.

Task tier: $Tier

Read any available plan files and inspect the repository only as needed.
Do not modify files.

Output exactly these sections:
1. Plan Verdict
2. Missing Steps
3. Optimization Suggestions
4. Risky Assumptions
5. Test Strategy
6. Better Batch Boundaries
7. Recommended Next Step
"@
    }
    "Checkpoint" {
@"
You are Claude Code reviewing a Codex implementation checkpoint during an active task.

Task tier: $Tier

Inspect the current repository state. If this is a git repo, use git diff and git diff --stat to review the latest batch.
Use the provided changed-file context when available.
Do not modify files.

Output exactly these sections:
1. Checkpoint Verdict (clean / minor-issues / needs-correction)
2. Major Findings
3. Regression Risks
4. Missing Tests
5. Batch Boundary Advice
6. Recommended Adjustments
7. Recommended Next Step
"@
    }
}

$relaxedCadenceContext = if ($ConsecutiveCleanCheckpointCount -ge 2) {
    "The calling orchestrator reports $ConsecutiveCleanCheckpointCount consecutive clean checkpoint reviews. Treat this as a relaxed-cadence review and focus primarily on new risk signals, direction changes, or layer crossings."
} else {
    "The calling orchestrator has not reached relaxed cadence yet. Perform a full review of the current checkpoint."
}

$prompt = @"
$modeInstructions

Working directory:
$WorkingDirectory

User request:
$UserRequest

Checkpoint summary:
$batchBlock

Consecutive clean checkpoint review count:
$ConsecutiveCleanCheckpointCount

Priority context paths:
$contextBlock

Cadence context:
$relaxedCadenceContext

Keep the review concise, concrete, and implementation-oriented.
Codex will make the final edits and decisions after reading your review.
"@

$result = Invoke-ClaudeWithFallbacks -Models $models -Prompt $prompt -Directory $WorkingDirectory

if ($result.ExitCode -ne 0) {
    Write-Error $result.Output
    exit $result.ExitCode
}

$logPath = Write-SkillLog -SkillName "cc-opus-review-loop" -Content $result.Output -Suffix $Mode.ToLowerInvariant()

Write-Output $result.Output
Write-Output ""
Write-Output ("[cc-opus-review-loop log] " + $logPath)
