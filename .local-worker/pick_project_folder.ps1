#Requires -Version 7.0
# Explicit-click folder picker invoked by folder_picker.native_pick().
# Contract: print one UTF-8 JSON object on stdout and nothing else.
#   {"status":"selected","project":"<abs path>"} | {"status":"cancelled"}
param([string]$InitialDirectory = '')

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms | Out-Null

$dialog = New-Object System.Windows.Forms.FolderBrowserDialog
$dialog.Description = '选择项目目录'
$dialog.ShowNewFolderButton = $true
if ($InitialDirectory) {
    if (Test-Path -LiteralPath $InitialDirectory -PathType Container) {
        try { $dialog.SelectedPath = (Resolve-Path -LiteralPath $InitialDirectory).ProviderPath } catch { }
    }
}

$choice = $dialog.ShowDialog()
if ($choice -eq [System.Windows.Forms.DialogResult]::OK -and $dialog.SelectedPath) {
    $payload = @{ status = 'selected'; project = $dialog.SelectedPath }
} else {
    $payload = @{ status = 'cancelled' }
}

# The parent captures stdout through a pipe with CREATE_NO_WINDOW, where PowerShell
# falls back to the ANSI code page (CP936 here) and mangles non-ASCII paths.
# Emit explicit UTF-8 bytes so the JSON contract holds for any directory name.
$bytes = [System.Text.Encoding]::UTF8.GetBytes(($payload | ConvertTo-Json -Compress))
$stdout = [Console]::OpenStandardOutput()
$stdout.Write($bytes, 0, $bytes.Length)
$stdout.Flush()