# Build and run an end-to-end upload/download test with SHA-256 verification.
$ErrorActionPreference = "Stop"

Push-Location $PSScriptRoot

$id = [guid]::NewGuid().ToString("N").Substring(0, 8)
$uploadFile = "fts_test_upload_$id.tmp"
$downloadFile = "fts_test_download_$id.tmp"
$storageFile = Join-Path "storage" $uploadFile
$serverOut = "fts_test_server_out_$id.tmp"
$serverErr = "fts_test_server_err_$id.tmp"

$server = $null
$passed = $false

try {
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host " Building FileTransferSystem            " -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    & ".\build.ps1"
    if ($LASTEXITCODE -ne 0) {
        throw "Build failed with exit code $LASTEXITCODE."
    }

    $serverExe = ".\build\Debug\server.exe"
    $clientExe = ".\build\Debug\client.exe"
    if (-not (Test-Path -LiteralPath $serverExe)) {
        throw "Server executable not found: $serverExe"
    }
    if (-not (Test-Path -LiteralPath $clientExe)) {
        throw "Client executable not found: $clientExe"
    }

    # Create a small temporary binary file (4 KB)
    $bytes = New-Object byte[] 4096
    (New-Object System.Random 42).NextBytes($bytes)
    $uploadPath = Join-Path $PSScriptRoot $uploadFile
    [System.IO.File]::WriteAllBytes($uploadPath, $bytes)

    Write-Host ""
    Write-Host "Starting server..." -ForegroundColor Cyan
    $server = Start-Process `
        -FilePath $serverExe `
        -WorkingDirectory $PSScriptRoot `
        -PassThru `
        -NoNewWindow `
        -RedirectStandardOutput $serverOut `
        -RedirectStandardError $serverErr

    # Wait until the server is accepting connections on port 8080
    $ready = $false
    $deadline = (Get-Date).AddSeconds(5)
    while ((Get-Date) -lt $deadline) {
        if ($server.HasExited) {
            $errText = if (Test-Path -LiteralPath $serverErr) { Get-Content -LiteralPath $serverErr -Raw } else { "" }
            throw "Server exited prematurely with code $($server.ExitCode). $errText"
        }
        $tcp = New-Object System.Net.Sockets.TcpClient
        try {
            $tcp.Connect("127.0.0.1", 8080)
            $ready = $true
            break
        } catch {
            Start-Sleep -Milliseconds 100
        } finally {
            $tcp.Dispose()
        }
    }
    if (-not $ready) {
        throw "Timed out waiting for server to listen on 127.0.0.1:8080."
    }

    Write-Host "Running upload/download test via client..." -ForegroundColor Cyan
    $commands = "upload $uploadFile`ndownload $uploadFile $downloadFile`nexit`n"
    $commands | & $clientExe
    if ($LASTEXITCODE -ne 0) {
        throw "Client exited with code $LASTEXITCODE."
    }

    if (-not (Test-Path -LiteralPath $storageFile)) {
        throw "Uploaded file missing in storage: $storageFile"
    }
    if (-not (Test-Path -LiteralPath $downloadFile)) {
        throw "Downloaded file missing: $downloadFile"
    }

    $origHash = (Get-FileHash -LiteralPath $uploadFile -Algorithm SHA256).Hash
    $storHash = (Get-FileHash -LiteralPath $storageFile -Algorithm SHA256).Hash
    $downHash = (Get-FileHash -LiteralPath $downloadFile -Algorithm SHA256).Hash

    Write-Host ""
    Write-Host "SHA-256 original  : $origHash"
    Write-Host "SHA-256 storage   : $storHash"
    Write-Host "SHA-256 downloaded: $downHash"

    if ($origHash -ne $storHash) {
        throw "Hash mismatch between original and storage copy."
    }
    if ($origHash -ne $downHash) {
        throw "Hash mismatch between original and downloaded copy."
    }

    $passed = $true
    Write-Host ""
    Write-Host "TEST PASSED: Upload and download hashes match." -ForegroundColor Green
} catch {
    Write-Host ""
    Write-Host "TEST FAILED: $_" -ForegroundColor Red
} finally {
    if ($null -ne $server -and -not $server.HasExited) {
        Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
        $server.WaitForExit(3000) | Out-Null
    }
    foreach ($tmp in @($uploadFile, $downloadFile, $storageFile, $serverOut, $serverErr)) {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }
    }
    Pop-Location
}

if ($passed) {
    exit 0
} else {
    exit 1
}
