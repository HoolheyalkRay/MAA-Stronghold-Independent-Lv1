param(
    [string]$TargetDir = "",
    [string]$SelfDeleteBat = "",
    [switch]$Silent
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Pause-IfInteractive {
    if (-not $Silent) {
        Write-Host ""
        Read-Host "按回车键退出"
    }
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  MAA 卫戍协议补丁 · 一键卸载并还原官方原版" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

if ([string]::IsNullOrWhiteSpace($TargetDir)) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "请选择已安装补丁的 MAA 根目录（包含 MAA.exe 的文件夹）"
    $dialog.ShowNewFolderButton = $false
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        Write-Host "已取消卸载。" -ForegroundColor Yellow
        exit 0
    }
    $TargetDir = $dialog.SelectedPath
}

$TargetDir = (Resolve-Path $TargetDir).Path
$backupRoot = Join-Path $TargetDir "_stronghold_patch_backup"
$backupFilesDir = Join-Path $backupRoot "files"
$installedManifestPath = Join-Path $backupRoot "installed_manifest.json"

if (-not (Test-Path $installedManifestPath)) {
    Write-Host ("[提示] 未在该目录检测到卫戍补丁备份记录（可能已卸载或未安装）: {0}" -f $TargetDir) -ForegroundColor Yellow
    Pause-IfInteractive
    exit 0
}

# 检查 MAA 是否仍在运行占用 DLL
foreach ($probe in @((Join-Path $TargetDir "MaaCore.dll"), (Join-Path $TargetDir "MAA.dll"))) {
    if (Test-Path $probe) {
        try {
            $fs = [System.IO.File]::Open($probe, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
            $fs.Close()
        } catch {
            Write-Host "[错误] 检测到 MAA 正在运行并占用文件，请先完全关闭 MAA 后再执行卸载！" -ForegroundColor Red
            Pause-IfInteractive
            exit 1
        }
    }
}

$record = Get-Content $installedManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json

# 1. 删除补丁新增的文件
foreach ($rel in $record.added_files) {
    $targetFile = Join-Path $TargetDir ($rel -replace '/', '\')
    if (Test-Path $targetFile) {
        Remove-Item -Force $targetFile
        Write-Host ("  [已清理新增] {0}" -f $rel) -ForegroundColor Yellow
    }
}

# 2. 原样还原所有备份的官方原版文件并做 SHA256 校验
foreach ($prop in $record.backed_up_files.PSObject.Properties) {
    $rel = $prop.Name
    $expectedHash = $prop.Value
    $bakSrc = Join-Path $backupFilesDir ($rel -replace '/', '\')
    $dest = Join-Path $TargetDir ($rel -replace '/', '\')

    if (-not (Test-Path $bakSrc)) {
        throw "备份文件缺失，无法安全还原: $bakSrc"
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    Copy-Item -Force $bakSrc $dest
    $actualHash = (Get-FileHash -Algorithm SHA256 $dest).Hash
    if ($actualHash -ne $expectedHash) {
        throw "还原校验失败: $rel"
    }
    Write-Host ("  [已还原原版] {0}" -f $rel) -ForegroundColor Green
}

# 3. 清理补丁自带卸载入口和备份目录
$droppedBat = Join-Path $TargetDir "一键卸载卫戍补丁.bat"
if ([string]::IsNullOrWhiteSpace($SelfDeleteBat) -and (Test-Path $droppedBat)) {
    Remove-Item -Force $droppedBat
}

# 将卸载脚本自身已加载进内存，可以直接安全删除 _stronghold_patch_backup
Remove-Item -Recurse -Force $backupRoot

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  卸载完成！目标 MAA 已 100% 还原为官方原版，无任何残留文件。" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green

if (-not [string]::IsNullOrWhiteSpace($SelfDeleteBat) -and (Test-Path $SelfDeleteBat)) {
    Pause-IfInteractive
    Start-Process -FilePath "cmd.exe" -ArgumentList "/c ping 127.0.0.1 -n 2 >nul & del /f /q `"$SelfDeleteBat`"" -WindowStyle Hidden
} else {
    Pause-IfInteractive
}
