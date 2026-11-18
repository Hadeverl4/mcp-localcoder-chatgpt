param([int]$Port = 0)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# Doc PORT tu .env neu khong truyen vao
if ($Port -eq 0) {
    $envFile = Join-Path $ScriptDir ".env"
    if (Test-Path $envFile) {
        $envPortLine = Get-Content $envFile | Where-Object { $_ -match "^\s*PORT\s*=" } | Select-Object -First 1
        if ($envPortLine) {
            $Port = [int](($envPortLine -split "=", 2)[1].Trim().Trim('"').Trim("'"))
        }
    }
}
if ($Port -eq 0) { $Port = 3002 }

# 1. Tat cac process tren Port MCP va Admin Port
$portsToStop = @($Port, 3001)
foreach ($p in $portsToStop) {
    $lines = netstat -ano | Select-String ":$p\s" | Select-String "LISTENING"
    foreach ($line in $lines) {
        $parts = ($line -replace '\s+', ' ').ToString().Trim().Split(' ')
        $processId = [int]$parts[-1]
        if ($processId -gt 0) {
            $proc = Get-Process -Id $processId -ErrorAction SilentlyContinue
            $name = if ($proc) { $proc.ProcessName } else { "unknown" }
            Write-Host "Dang tat PID $processId ($name) tren port $p..." -ForegroundColor Yellow
            Stop-Process -Id $processId -Force -ErrorAction SilentlyContinue
        }
    }
}

# 2. Tat Tailscale Funnel
if (Get-Command tailscale -ErrorAction SilentlyContinue) {
    Write-Host "Dang tat Tailscale Funnel..." -ForegroundColor Cyan
    & tailscale funnel --https=443 off 2>&1 | Out-Null
    Write-Host "Tailscale Funnel: Da tat" -ForegroundColor Green
}

Write-Host ""
Write-Host "Da tat toan bo MCP Server va Tunnel thanh cong!" -ForegroundColor Green