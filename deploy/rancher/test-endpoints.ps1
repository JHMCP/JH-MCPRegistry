# MCP Registry Endpoint Testing Script (PowerShell)
# Tests all required endpoints and validates CORS headers

param(
    [string]$Namespace = "mcp-registry",
    [string]$ServiceName = "mcp-registry",
    [string]$IngressName = "mcp-registry-ingress"
)

$ErrorActionPreference = "Stop"

Write-Host "Determining registry URL..." -ForegroundColor Yellow

# Try to get from ingress first
try {
    $ingressHost = kubectl get ingress $IngressName -n $Namespace -o jsonpath='{.spec.rules[0].host}' 2>$null
    if ($ingressHost) {
        $registryUrl = "https://$ingressHost"
        Write-Host "Found ingress host: $ingressHost" -ForegroundColor Green
    } else {
        throw "Ingress not found"
    }
} catch {
    # Fallback to port-forward
    Write-Host "Ingress not found, using port-forward..." -ForegroundColor Yellow
    $registryUrl = "http://localhost:8080"
    
    # Check if port-forward is already running
    $portForward = Get-NetTCPConnection -LocalPort 8080 -ErrorAction SilentlyContinue
    if (-not $portForward) {
        Write-Host "Starting port-forward..." -ForegroundColor Yellow
        Start-Process kubectl -ArgumentList "port-forward", "service/$ServiceName", "8080:80", "-n", $Namespace -WindowStyle Hidden
        Start-Sleep -Seconds 3
        Write-Host "Port-forward started" -ForegroundColor Green
        Write-Host "Remember to stop the port-forward process when done" -ForegroundColor Yellow
    }
}

Write-Host "`nTesting MCP Registry endpoints at: $registryUrl`n" -ForegroundColor Yellow

$testsPassed = 0
$testsFailed = 0
$serverName = $null
$version = $null

# Test function
function Test-Endpoint {
    param(
        [string]$Method,
        [string]$Endpoint,
        [string]$Description,
        [int]$ExpectedStatus = 200
    )
    
    Write-Host "Testing: $Description" -ForegroundColor Yellow
    Write-Host "  Endpoint: $Method $Endpoint" -ForegroundColor Yellow
    
    try {
        if ($Method -eq "OPTIONS") {
            $response = Invoke-WebRequest -Uri "$registryUrl$Endpoint" -Method OPTIONS `
                -Headers @{
                    "Origin" = "https://github.com"
                    "Access-Control-Request-Method" = "GET"
                } -UseBasicParsing -ErrorAction Stop
        } else {
            $response = Invoke-WebRequest -Uri "$registryUrl$Endpoint" -UseBasicParsing -ErrorAction Stop
        }
        
        $httpCode = [int]$response.StatusCode
        
        if ($httpCode -eq $ExpectedStatus) {
            Write-Host "  ✓ Status: $httpCode (Expected: $ExpectedStatus)" -ForegroundColor Green
        } else {
            Write-Host "  ✗ Status: $httpCode (Expected: $ExpectedStatus)" -ForegroundColor Red
            return $false
        }
        
        # Check CORS headers
        if ($Method -eq "GET" -or $Method -eq "OPTIONS") {
            Write-Host "  Checking CORS headers..." -ForegroundColor Yellow
            $corsHeaders = $response.Headers | Where-Object { $_.Keys -like "*access-control*" }
            if ($corsHeaders) {
                Write-Host "  ✓ CORS headers present:" -ForegroundColor Green
                $response.Headers.GetEnumerator() | Where-Object { $_.Key -like "*access-control*" } | ForEach-Object {
                    Write-Host "    $($_.Key): $($_.Value)" -ForegroundColor Gray
                }
            } else {
                Write-Host "  ✗ CORS headers missing" -ForegroundColor Red
                return $false
            }
        }
        
        Write-Host ""
        return $true, $response.Content
    } catch {
        Write-Host "  ✗ Error: $_" -ForegroundColor Red
        Write-Host ""
        return $false, $null
    }
}

# Test 1: List all servers
$result = Test-Endpoint -Method "GET" -Endpoint "/v0.1/servers" -Description "List all MCP servers" -ExpectedStatus 200
if ($result[0]) {
    $testsPassed++
    
    # Try to get a server name from the response
    try {
        $servers = $result[1] | ConvertFrom-Json
        if ($servers -and $servers.Count -gt 0) {
            $serverName = $servers[0].name
            Write-Host "Found server: $serverName`n" -ForegroundColor Green
        }
    } catch {
        Write-Host "Could not parse server list" -ForegroundColor Yellow
    }
} else {
    $testsFailed++
}

# Test 2: Get latest version (if we found a server)
if ($serverName) {
    $result = Test-Endpoint -Method "GET" -Endpoint "/v0.1/servers/$serverName/versions/latest" `
        -Description "Get latest version of $serverName" -ExpectedStatus 200
    if ($result[0]) {
        $testsPassed++
        
        # Extract version for next test
        try {
            $versionData = $result[1] | ConvertFrom-Json
            $version = $versionData.version
            if ($version) {
                Write-Host "Found version: $version`n" -ForegroundColor Green
            }
        } catch {
            Write-Host "Could not parse version data" -ForegroundColor Yellow
        }
    } else {
        $testsFailed++
    }
    
    # Test 3: Get specific version (if we found a version)
    if ($version) {
        $result = Test-Endpoint -Method "GET" -Endpoint "/v0.1/servers/$serverName/versions/$version" `
            -Description "Get version $version of $serverName" -ExpectedStatus 200
        if ($result[0]) {
            $testsPassed++
        } else {
            $testsFailed++
        }
    }
} else {
    Write-Host "Skipping version tests (no server found in list)`n" -ForegroundColor Yellow
}

# Test 4: CORS preflight (OPTIONS)
$result = Test-Endpoint -Method "OPTIONS" -Endpoint "/v0.1/servers" -Description "CORS preflight request" -ExpectedStatus 200
if ($result[0]) {
    $testsPassed++
} else {
    $testsFailed++
}

# Test 5: Health check (if available)
$result = Test-Endpoint -Method "GET" -Endpoint "/health" -Description "Health check endpoint" -ExpectedStatus 200
if ($result[0]) {
    $testsPassed++
} else {
    Write-Host "Health endpoint not available (this is optional)`n" -ForegroundColor Yellow
}

# Summary
Write-Host "`n=== Test Summary ===" -ForegroundColor Yellow
Write-Host "Passed: $testsPassed" -ForegroundColor Green
if ($testsFailed -gt 0) {
    Write-Host "Failed: $testsFailed" -ForegroundColor Red
    exit 1
} else {
    Write-Host "All tests passed!" -ForegroundColor Green
    exit 0
}

