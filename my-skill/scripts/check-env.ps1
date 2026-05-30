# check-env.ps1 — Non-interactive env var check for agents/CI.
# Exit 0 if all required checks pass; exit 1 if any required check fails.
# Usage: pwsh -File scripts/check-env.ps1

$ErrorActionPreference = "Stop"

function Test-EnvVar {
    param(
        [string]$Name,
        [bool]$Required = $true,
        [string]$Hint = ""
    )

    $raw = [Environment]::GetEnvironmentVariable($Name)
    $present = -not [string]::IsNullOrWhiteSpace($raw)
    $masked = if ($present) { "***set*** (len=$($raw.Length))" } else { "(not set)" }

    $status = if ($present) { "PASS" } elseif ($Required) { "FAIL" } else { "SKIP" }

    [PSCustomObject]@{
        Name     = $Name
        Required = $Required
        Status   = $status
        Value    = $masked
        Hint     = $Hint
    }
}

$checks = @(
    (Test-EnvVar -Name "OPENAI_API_KEY" -Required $false -Hint "Direct OpenAI API")
    (Test-EnvVar -Name "OPENROUTER_API_KEY" -Required $false -Hint "OpenRouter; see references/openrouter-config.md")
    (Test-EnvVar -Name "OPENROUTER_HTTP_REFERER" -Required $false -Hint "Recommended for OpenRouter")
    (Test-EnvVar -Name "OPENROUTER_APP_NAME" -Required $false -Hint "Optional X-Title header")
    (Test-EnvVar -Name "DOCKER_HOST" -Required $false -Hint "Only if using remote Docker daemon")
    (Test-EnvVar -Name "NODE_ENV" -Required $false -Hint "development | production")
)

# At least one LLM provider key should exist for agent workflows
$hasLlmKey = (
    -not [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable("OPENAI_API_KEY")) -or
    -not [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable("OPENROUTER_API_KEY"))
)

Write-Output "ENV_CHECK_BEGIN"
Write-Output "timestamp=$(Get-Date -Format o)"

foreach ($c in $checks) {
    $req = if ($c.Required) { "required" } else { "optional" }
    $hint = if ($c.Hint) { " hint=$($c.Hint)" } else { "" }
    Write-Output ("{0} name={1} required={2} value={3}{4}" -f $c.Status, $c.Name, $req, $c.Value, $hint)
}

$llmStatus = if ($hasLlmKey) { "PASS" } else { "FAIL" }
Write-Output "$llmStatus name=LLM_PROVIDER_KEY required=optional value=$(if ($hasLlmKey) { 'OPENAI_API_KEY or OPENROUTER_API_KEY set' } else { 'neither OPENAI_API_KEY nor OPENROUTER_API_KEY set' }) hint=At least one recommended for model calls"

# Docker CLI probe (optional; does not require DOCKER_HOST on local Desktop)
$dockerStatus = "SKIP"
$dockerDetail = "docker CLI not tested"
if (Get-Command docker -ErrorAction SilentlyContinue) {
    try {
        $null = docker info 2>&1
        if ($LASTEXITCODE -eq 0) {
            $dockerStatus = "PASS"
            $dockerDetail = "docker info succeeded"
        } else {
            $dockerStatus = "FAIL"
            $dockerDetail = "docker info exit code $LASTEXITCODE"
        }
    } catch {
        $dockerStatus = "FAIL"
        $dockerDetail = $_.Exception.Message
    }
} else {
    $dockerDetail = "docker not in PATH"
}

Write-Output "$dockerStatus name=DOCKER_DAEMON required=optional value=$dockerDetail hint=See references/docker-debug.md"

$failCount = @($checks | Where-Object { $_.Status -eq "FAIL" }).Count
if (-not $hasLlmKey) { $failCount++ }
if ($dockerStatus -eq "FAIL") { $failCount++ }

$requiredFails = @($checks | Where-Object { $_.Required -and $_.Status -eq "FAIL" }).Count

Write-Output "summary fail_count=$failCount required_fail_count=$requiredFails llm_key=$hasLlmKey docker=$dockerStatus"
Write-Output "ENV_CHECK_END"

if ($requiredFails -gt 0 -or $failCount -gt 0) {
    exit 1
}
exit 0
