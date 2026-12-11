param(
    [string]$Version = "v1.0.0",
    [string]$RepoRoot = "",
    [string]$BuildBinDir = "",
    [string]$OutputZip = ""
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $RepoRoot = (Resolve-Path (Join-Path $ScriptDir "..\..")).Path
}
if ([string]::IsNullOrWhiteSpace($BuildBinDir)) {
    $BuildBinDir = Join-Path $RepoRoot "build\bin\Release"
}
if ([string]::IsNullOrWhiteSpace($OutputZip)) {
    $OutputZip = Join-Path (Split-Path -Parent $RepoRoot) ("MAA-Stronghold-Lv1-Patch-{0}.zip" -f $Version)
}

$baseCommit = (git -C $RepoRoot rev-parse --short dev-v2 2>$null)
if ([string]::IsNullOrWhiteSpace($baseCommit)) { $baseCommit = "dev-v2" }

$payloadMap = [ordered]@{
    "MaaCore.dll"                                            = Join-Path $BuildBinDir "MaaCore.dll"
    "MAA.dll"                                                = Join-Path $BuildBinDir "MAA.dll"
    "resource/stronghold_protocol/regulation/economy.json"   = Join-Path $RepoRoot "resource\stronghold_protocol\regulation\economy.json"
    "resource/stronghold_protocol/regulation/operators.json" = Join-Path $RepoRoot "resource\stronghold_protocol\regulation\operators.json"
    "resource/stronghold_protocol/regulation/purchase.json"  = Join-Path $RepoRoot "resource\stronghold_protocol\regulation\purchase.json"
    "resource/stronghold_protocol/regulation/tiles.json"     = Join-Path $RepoRoot "resource\stronghold_protocol\regulation\tiles.json"
    "resource/tasks/StrongholdProtocol/StrongholdProtocol.json" = Join-Path $RepoRoot "resource\tasks\StrongholdProtocol\StrongholdProtocol.json"
}

$stageDir = Join-Path ([System.IO.Path]::GetTempPath()) ("maa_stronghold_patch_stage_" + [guid]::NewGuid().ToString("N"))
$pkgRoot = Join-Path $stageDir "MAA-Stronghold-Lv1-Patch"
$payloadStage = Join-Path $pkgRoot "payload"
New-Item -ItemType Directory -Force -Path $payloadStage | Out-Null

$fileHashes = [ordered]@{}
try {
    foreach ($rel in $payloadMap.Keys) {
        $src = $payloadMap[$rel]
        if (-not (Test-Path $src)) {
            throw "Missing build artifact or resource: $src"
        }
        $dst = Join-Path $payloadStage ($rel -replace '/', '\')
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
        Copy-Item -Force $src $dst
        $fileHashes[$rel] = (Get-FileHash -Algorithm SHA256 $src).Hash
    }

    foreach ($scriptFile in @("install.ps1", "uninstall.ps1", "一键安装补丁.bat", "一键卸载还原.bat")) {
        Copy-Item -Force (Join-Path $ScriptDir $scriptFile) (Join-Path $pkgRoot $scriptFile)
    }

    $readmeSrc = Join-Path $RepoRoot "README_Stronghold.md"
    if (Test-Path $readmeSrc) {
        Copy-Item -Force $readmeSrc (Join-Path $pkgRoot "使用说明.md")
    }

    $manifestObj = [ordered]@{
        name          = "MAA-Stronghold-Independent-Lv1-Patch"
        patch_version = $Version
        base_commit   = $baseCommit
        runtime       = "net10.0-windows-x64"
        built_at      = (Get-Date).ToString("o")
        files         = $fileHashes
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText((Join-Path $pkgRoot "manifest.json"), ($manifestObj | ConvertTo-Json -Depth 5), $utf8NoBom)

    if (Test-Path $OutputZip) { Remove-Item -Force $OutputZip }
    [System.IO.Compression.ZipFile]::CreateFromDirectory($stageDir, $OutputZip, [System.IO.Compression.CompressionLevel]::Optimal, $false)

    $zipInfo = Get-Item $OutputZip
    Write-Host ("PATCH_ZIP_OK: {0} ({1:N2} MB)" -f $OutputZip, ($zipInfo.Length / 1MB))
} finally {
    if (Test-Path $stageDir) {
        Remove-Item -Recurse -Force $stageDir
    }
}
