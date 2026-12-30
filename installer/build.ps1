param(
    [string]$PayloadExe = ""
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($PayloadExe)) {
    $PayloadExe = Join-Path $root "build\windows\XingQiongJiShi.exe"
}
if (-not (Test-Path -LiteralPath $PayloadExe)) { throw "找不到 Godot 导出文件：$PayloadExe" }

$csc = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$fw = Split-Path -Parent $csc
$cscArgsBase = @("/nologo", "/platform:x64", "/optimize+")
$refs = @("System.dll", "System.Core.dll", "System.Drawing.dll", "System.Windows.Forms.dll", "System.IO.Compression.dll", "System.IO.Compression.FileSystem.dll") |
    ForEach-Object { "/reference:$fw\$_" }
$icon = Join-Path $root "godot\icon.ico"
$manifest = Join-Path $PSScriptRoot "app.manifest"
$buildDir = Join-Path $PSScriptRoot "build"
$stage = Join-Path $PSScriptRoot "staging"
$payloadZip = Join-Path $buildDir "payload.zip"
New-Item -ItemType Directory -Force -Path $buildDir | Out-Null

Write-Host "[1/3] 编译卸载程序…"
& $csc @cscArgsBase "/target:winexe" "/win32icon:$icon" "/win32manifest:$manifest" "/define:UNINSTALLER" @refs "/out:$buildDir\Uninstall.exe" `
    (Join-Path $PSScriptRoot "Uninstaller.cs") (Join-Path $PSScriptRoot "InstallUtil.cs") (Join-Path $PSScriptRoot "AssemblyInfo.cs")
if ($LASTEXITCODE -ne 0) { throw "卸载程序编译失败" }

Write-Host "[2/3] 组装并压缩 payload…"
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage | Out-Null
Copy-Item -LiteralPath $PayloadExe -Destination (Join-Path $stage "XingQiongJiShi.exe")
Copy-Item -LiteralPath (Join-Path $buildDir "Uninstall.exe") -Destination (Join-Path $stage "Uninstall.exe")
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "resources\usage.txt") -Destination (Join-Path $stage "usage.txt")
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "resources\notices.txt") -Destination (Join-Path $stage "notices.txt")
if (Test-Path -LiteralPath $payloadZip) { Remove-Item -LiteralPath $payloadZip -Force }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory($stage, $payloadZip, [System.IO.Compression.CompressionLevel]::Optimal, $false)

Write-Host "[3/3] 编译正式安装程序…"
$setup = Join-Path $root "星穹纪事-Setup-4.8.0.exe"
& $csc @cscArgsBase "/target:winexe" "/win32icon:$icon" "/win32manifest:$manifest" @refs `
    "/resource:$payloadZip,payload.zip" `
    "/resource:$PSScriptRoot\resources\usage.txt,usage.txt" `
    "/resource:$PSScriptRoot\resources\notices.txt,notices.txt" `
    "/out:$setup" `
    (Join-Path $PSScriptRoot "Setup.cs") (Join-Path $PSScriptRoot "InstallEngine.cs") (Join-Path $PSScriptRoot "InstallerUi.cs") (Join-Path $PSScriptRoot "InstallUtil.cs") (Join-Path $PSScriptRoot "AssemblyInfo.cs")
if ($LASTEXITCODE -ne 0) { throw "安装程序编译失败" }

Get-Item -LiteralPath $setup, (Join-Path $buildDir "Uninstall.exe"), $payloadZip |
    Select-Object Name, @{n = "MiB"; e = { [math]::Round($_.Length / 1MB, 2) } } |
    Format-Table -AutoSize
