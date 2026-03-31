param(
    [Parameter(Mandatory = $true)]
    [string]$UserRequest,

    [string]$WorkingDirectory = (Get-Location).Path,

    [string[]]$ContextPaths = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "..\..\_shared\cc-shared.ps1")

Load-ClaudeOAuthToken
Assert-ClaudeAvailable -SkillName "cc-opus-first-pass"

$resolvedContextPaths = @(Resolve-ContextPaths -BaseDirectory $WorkingDirectory -Paths $ContextPaths)
$contextBlock = Format-ContextBlock -ResolvedPaths $resolvedContextPaths
$models = Get-ModelOrderForTier -Role "analysis"

$prompt = @"
You are Claude Code Opus doing the first pass in a 3-tier coding workflow.

Stage 1: you analyze the request, classify it into one of three tiers, and produce a concrete analysis brief.
Stage 2: Codex will inspect your output, route to the correct tier workflow, and proceed.

Do not modify files. Read and analyze only.

Working directory:
$WorkingDirectory

Priority context paths:
$contextBlock

User request:
$UserRequest

## 3-Tier Classification

Classify into exactly one tier: TINY, MEDIUM, or HIGH-RISK.

The classifier is risk-first: the highest-risk signal present determines the tier.

Risk signals to evaluate:
- Files / modules / layers crossed
- Auth / security impact
- State / concurrency impact
- Schema / migration impact
- Build / dependency / config impact
- Public API surface changes
- Blast radius clarity
- Design tradeoff depth

Decision:
- TINY: All signals low. Roughly 15 lines or fewer, 1 file, obvious blast radius, no risky signals. Codex handles directly.
- MEDIUM: Any moderate signal (2-4 files, one module boundary, limited API change, straightforward state) but no high signals. Sonnet-first implementation.
- HIGH-RISK: Any high signal (crosses modules or layers, auth or security, complex state or concurrency, schema migrations, broad config or build, public API redesign, unclear blast radius, or significant design tradeoffs). Opus-first full orchestration.

Highest-risk signal wins. A one-file auth change is HIGH-RISK, not TINY. A 200-line local rename is MEDIUM, not HIGH-RISK.

Output exactly these sections with concise, concrete content:
1. Tier Verdict: TINY, MEDIUM, or HIGH-RISK
2. Risk Signal Assessment (which signals triggered and at what level)
3. Why (concise justification for the tier)
4. Likely Affected Files
5. Implementation Plan
6. Risks and Edge Cases
7. Suggested Tests
8. Patch Sketch
"@

$result = Invoke-ClaudeWithFallbacks -Models $models -Prompt $prompt -Directory $WorkingDirectory

if ($result.ExitCode -ne 0) {
    Write-Error $result.Output
    exit $result.ExitCode
}

$logPath = Write-SkillLog -SkillName "cc-opus-first-pass" -Content $result.Output

Write-Output $result.Output
Write-Output ""
Write-Output ("[cc-opus-first-pass log] " + $logPath)
