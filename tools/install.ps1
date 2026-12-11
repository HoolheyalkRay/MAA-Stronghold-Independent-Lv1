param(
    [string]$TargetDir = "",
    [switch]$Silent
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PayloadDir = Join-Path $ScriptDir "payload"
$ManifestPath = Join-Path $ScriptDir "manifest.json"

function Pause-IfInteractive {
    if (-not $Silent) {
        Write-Host ""
        Read-Host "按回车键退出"
    }
}

if (-not (Test-Path $ManifestPath) -or -not (Test-Path $PayloadDir)) {
    Write-Host "[错误] 补丁包不完整，缺少 manifest.json 或 payload 目录。请确保已将压缩包完整解压后再运行！" -ForegroundColor Red
    Pause-IfInteractive
    exit 1
}

$manifest = Get-Content $ManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ("  MAA 卫戍协议 · 独立模拟规程1 全策略刷角标补丁 ({0})" -f $manifest.patch_version) -ForegroundColor Cyan
Write-Host ("  适配 MAA 基准: {0} (.NET 10 dev-v2)" -f $manifest.base_commit) -ForegroundColor Gray
Write-Host "  特性: 即插即用 / 不动原配置 / 自动备份 / 一键卸载零残留" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

if ([string]::IsNullOrWhiteSpace($TargetDir)) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "请选择你的 MAA 根目录（包含 MAA.exe 的文件夹）"
    $dialog.ShowNewFolderButton = $false
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        Write-Host "已取消安装。" -ForegroundColor Yellow
        exit 0
    }
    $TargetDir = $dialog.SelectedPath
}

$TargetDir = (Resolve-Path $TargetDir).Path
$maaExe = Join-Path $TargetDir "MAA.exe"
$maaCore = Join-Path $TargetDir "MaaCore.dll"
$maaDll = Join-Path $TargetDir "MAA.dll"
$runtimeCfg = Join-Path $TargetDir "MAA.runtimeconfig.json"

if (-not (Test-Path $maaExe) -or -not (Test-Path $maaCore)) {
    Write-Host ("[错误] 所选目录不是有效的 MAA 目录（未找到 MAA.exe 或 MaaCore.dll）: {0}" -f $TargetDir) -ForegroundColor Red
    Pause-IfInteractive
    exit 1
}

# 检查 .NET 10 兼容性，避免破坏老版本 .NET 8 MAA
if (Test-Path $runtimeCfg) {
    $rtText = Get-Content $runtimeCfg -Raw -Encoding UTF8
    if ($rtText -notmatch '"10\.') {
        Write-Host "[警告] 检测到目标 MAA 并非 .NET 10 版本（可能是较旧的正式版）。" -ForegroundColor Yellow
        Write-Host "       强行覆写 MAA.dll 可能导致闪退，建议先将官方 MAA 更新至最新测试版/v6(dev-v2)，或直接使用 Release 里的绿色独立版！" -ForegroundColor Yellow
        if (-not $Silent) {
            $ans = Read-Host "仍要继续安装请输入 Y，否则按回车取消"
            if ($ans -ine "Y") {
                Write-Host "已取消安装，未修改任何文件。" -ForegroundColor Yellow
                exit 0
            }
        } else {
            throw "Incompatible MAA runtime version in $runtimeCfg"
        }
    }
}

# 检查目标目录的 MAA.exe / MaaCore.dll 是否被占用
foreach ($probe in @($maaCore, $maaDll)) {
    if (Test-Path $probe) {
        try {
            $fs = [System.IO.File]::Open($probe, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
            $fs.Close()
        } catch {
            Write-Host "[错误] 检测到 MAA 正在运行并占用文件，请先完全关闭 MAA 后再重新安装！" -ForegroundColor Red
            Pause-IfInteractive
            exit 1
        }
    }
}

$backupRoot = Join-Path $TargetDir "_stronghold_patch_backup"
$backupFilesDir = Join-Path $backupRoot "files"
$installedManifestPath = Join-Path $backupRoot "installed_manifest.json"

$backedUp = @{}
$addedFiles = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase)

if (Test-Path $installedManifestPath) {
    Write-Host "[提示] 检测到该目录已安装过本补丁，将执行原地升级并保留最初的官方原版备份..." -ForegroundColor Yellow
    $prev = Get-Content $installedManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($p in $prev.backed_up_files.PSObject.Properties) {
        $backedUp[$p.Name] = $p.Value
    }
    foreach ($a in $prev.added_files) {
        [void]$addedFiles.Add($a)
    }
} else {
    New-Item -ItemType Directory -Force -Path $backupFilesDir | Out-Null
}

# 1. 逐个备份被覆写的原版文件、记录新增文件
$payloadFiles = Get-ChildItem -Path $PayloadDir -Recurse -File
foreach ($pf in $payloadFiles) {
    $rel = $pf.FullName.Substring($PayloadDir.Length + 1) -replace '\\', '/'
    $dest = Join-Path $TargetDir ($rel -replace '/', '\')

    if (-not $backedUp.ContainsKey($rel) -and -not $addedFiles.Contains($rel)) {
        if (Test-Path $dest) {
            $bakDest = Join-Path $backupFilesDir ($rel -replace '/', '\')
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bakDest) | Out-Null
            Copy-Item -Force $dest $bakDest
            $origHash = (Get-FileHash -Algorithm SHA256 $dest).Hash
            $backedUp[$rel] = $origHash
            Write-Host ("  [备份原版] {0}" -f $rel) -ForegroundColor DarkGray
        } else {
            [void]$addedFiles.Add($rel)
            Write-Host ("  [标记新增] {0}" -f $rel) -ForegroundColor DarkGray
        }
    }
}

# 2. 写入补丁文件并校验 SHA256
foreach ($pf in $payloadFiles) {
    $rel = $pf.FullName.Substring($PayloadDir.Length + 1) -replace '\\', '/'
    $dest = Join-Path $TargetDir ($rel -replace '/', '\')
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    Copy-Item -Force $pf.FullName $dest
    $hSrc = (Get-FileHash -Algorithm SHA256 $pf.FullName).Hash
    $hDst = (Get-FileHash -Algorithm SHA256 $dest).Hash
    if ($hSrc -ne $hDst) {
        throw "文件校验失败: $rel"
    }
    Write-Host ("  [已安装]   {0}" -f $rel) -ForegroundColor Green
}

# 3. 保存卸载清单并投放一键卸载脚本到目标 MAA 根目录
$uninstallPs1Src = Join-Path $ScriptDir "uninstall.ps1"
Copy-Item -Force $uninstallPs1Src (Join-Path $backupRoot "uninstall.ps1")

$uninstallBatPath = Join-Path $TargetDir "一键卸载卫戍补丁.bat"
$uninstallBatContent = @"
@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0_stronghold_patch_backup\uninstall.ps1" -TargetDir "%~dp0" -SelfDeleteBat "%~f0"
"@
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($uninstallBatPath, $uninstallBatContent, $utf8NoBom)

$installedRecord = [ordered]@{
    patch_version   = $manifest.patch_version
    base_commit     = $manifest.base_commit
    installed_at    = (Get-Date).ToString("o")
    backed_up_files = $backedUp
    added_files     = @($addedFiles)
}
$installedJson = $installedRecord | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText($installedManifestPath, $installedJson, $utf8NoBom)

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  安装成功！你的原版配置 (config/) 完好无损。" -ForegroundColor Green
Write-Host "  1. 打开 MAA -> 小工具 -> 卫戍协议 -> 选择「独立模拟 · 规程等级 1」即可开始刷取。" -ForegroundColor White
Write-Host "  2. 建议在 MAA 设置里暂时关闭「自动更新」，避免被官方更新覆盖回原版。" -ForegroundColor Yellow
Write-Host "  3. 用完随时双击 MAA 目录下的「一键卸载卫戍补丁.bat」即可 100% 还原原版、零残留！" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
Pause-IfInteractive
