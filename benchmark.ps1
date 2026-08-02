param (
    [int]$NumTests = 20
)

$apiKey = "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"
$apiUrl = "https://integrate.api.nvidia.com/v1/chat/completions"

$headers = @{
    "Content-Type"  = "application/json"
    "Authorization" = "Bearer $apiKey"
}

$body = @{
    model       = "meta/llama-3.1-8b-instruct"
    messages    = @(
        @{ role = "system"; content = "You are Monk in a 2D fantasy RPG. Keep answers short." },
        @{ role = "user"; content = "Hello! What can you tell me about the ancient beings?" }
    )
    max_tokens  = 100
    temperature = 0.8
} | ConvertTo-Json -Depth 5

$totalLatency = 0
$latencies = @()

Write-Host "Starting benchmark with $NumTests test conversations..."
Write-Host "Hardware (Client): " (Get-WmiObject Win32_Processor).Name

for ($i = 1; $i -le $NumTests; $i++) {
    Write-Host "Running request $i..." -NoNewline
    $time = Measure-Command {
        try {
            $response = Invoke-RestMethod -Uri $apiUrl -Method Post -Headers $headers -Body $body -ErrorAction Stop
        }
        catch {
            Write-Host " (Error: $_)"
        }
    }
    $latencyMs = [math]::Round($time.TotalMilliseconds)
    Write-Host " Response Time: ${latencyMs}ms"
    $latencies += $latencyMs
    $totalLatency += $latencyMs
    Start-Sleep -Seconds 1
}

$avgLatency = [math]::Round($totalLatency / $NumTests)
Write-Host ""
Write-Host "--- Benchmark Results ---"
Write-Host "Model used: meta/llama-3.1-8b-instruct (NVIDIA NIM Cloud)"
Write-Host "Total test requests: $NumTests"
Write-Host "Average Response Latency: ${avgLatency}ms"
Write-Host "Min Latency: $(($latencies | Measure-Object -Minimum).Minimum)ms"
Write-Host "Max Latency: $(($latencies | Measure-Object -Maximum).Maximum)ms"
