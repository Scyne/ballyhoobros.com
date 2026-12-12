@echo off
rem Ballyhoo Imager Downloader (Windows)
rem This file is a batch file and a PowerShell script in one. The line
rem below hands the PowerShell half (everything after the #PS-BEGIN
rem marker line) to PowerShell, then the batch half stops.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s = Get-Content -LiteralPath '%~f0' -Raw; $m = [regex]::Match($s, '(?m)^#PS-BEGIN\r?$'); if (-not $m.Success) { Write-Host 'This downloader file is damaged: its PowerShell section was not found.'; Read-Host 'Press Enter to close'; exit 1 }; Invoke-Expression $s.Substring($m.Index + $m.Length)"
exit /b
#PS-BEGIN
# Ballyhoo Imager Downloader (PowerShell half)
# Downloads the Ballyhoo Drive Imager app and the master drive image from
# Google Drive, then opens the Imager. Everything it downloads is chosen
# by the manifest at ballyhoobros.com, so when the image is updated, every
# copy of this downloader picks up the new files automatically.
#
# Overrides (used for testing):
#   BALLYHOO_MANIFEST_URL  - where to read the manifest from
#   BALLYHOO_DEST_PARENT   - skip the folder picker, use this parent folder

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

$manifestUrl = 'https://ballyhoobros.com/archive/imager-manifest.json'
if ($env:BALLYHOO_MANIFEST_URL) { $manifestUrl = $env:BALLYHOO_MANIFEST_URL }

function Get-ImagerFile($entry, $label, $dest) {
    $out = Join-Path $dest $entry.fileName
    if (Test-Path -LiteralPath $out) {
        $existing = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash
        if ($existing -ieq $entry.sha256) {
            Write-Host "$label is already downloaded and verified. Skipping."
            return $out
        }
    }
    $url = "https://drive.usercontent.google.com/download?id=$($entry.driveId)&export=download&confirm=t"
    Write-Host "Downloading $label ($($entry.bytes) bytes). This can take a while..."
    Invoke-WebRequest -Uri $url -OutFile $out
    $len = (Get-Item -LiteralPath $out).Length
    if ($len -ne $entry.bytes) {
        throw "$label came down the wrong size ($len bytes, expected $($entry.bytes)). Run the downloader again."
    }
    Write-Host "Verifying $label..."
    $hash = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash
    if ($hash -ine $entry.sha256) {
        throw "$label failed its checksum check. Delete it from the Ballyhoo Imager folder and run this downloader again."
    }
    return $out
}

try {
    Write-Host 'Ballyhoo Imager Downloader'
    Write-Host 'Checking ballyhoobros.com for the latest files...'
    $m = Invoke-RestMethod -Uri $manifestUrl
    if (-not $m.image -or -not $m.windowsApp) { throw 'The file list from ballyhoobros.com was incomplete.' }
    Write-Host "Master image version: $($m.image.version)"

    $downloads = (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path
    $parent = $downloads
    if ($env:BALLYHOO_DEST_PARENT) {
        $parent = $env:BALLYHOO_DEST_PARENT
    } else {
        Add-Type -AssemblyName System.Windows.Forms
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Where should the Ballyhoo Imager go? A folder named Ballyhoo Imager will be created there.'
        $dlg.SelectedPath = $downloads
        $dlg.ShowNewFolderButton = $true
        if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $parent = $dlg.SelectedPath }
    }
    $dest = Join-Path $parent 'Ballyhoo Imager'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Write-Host "Files will be saved to: $dest"
    Write-Host ''

    $exe = Get-ImagerFile $m.windowsApp 'the Drive Imager app' $dest
    $img = Get-ImagerFile $m.image 'the master image' $dest

    Unblock-File -LiteralPath $exe -ErrorAction SilentlyContinue
    Unblock-File -LiteralPath $img -ErrorAction SilentlyContinue

    Write-Host ''
    Write-Host 'Opening the Ballyhoo Drive Imager...'
    Start-Process -FilePath $exe
    Write-Host 'Done. The Drive Imager is open, with the master image right beside it.'
} catch {
    Write-Host ''
    Write-Host "Something went wrong: $($_.Exception.Message)"
    Write-Host 'You can run this downloader again; finished downloads are kept and verified, not repeated.'
}
Read-Host 'Press Enter to close'
