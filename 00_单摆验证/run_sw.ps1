param([string]$Mode = 'probe')
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
Add-Content .\LOG.md "`n### run_sw.ps1 $Mode`nCommand: powershell -NoProfile -ExecutionPolicy Bypass -File .\run_sw.ps1 -Mode $Mode"
$install = 'C:\SW2025\SW\SOLIDWORKS'
$refs = @("$install\SolidWorks.Interop.sldworks.dll", "$install\SolidWorks.Interop.swconst.dll")
foreach ($ref in $refs) { [void][Reflection.Assembly]::LoadFrom($ref) }
try {
 if ($Mode -eq 'macro') {
  $source = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'LinkBuilder.bas'))
  [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'LinkBuilder.swb'),$source,[Text.Encoding]::Default)
  if (Test-Path -LiteralPath .\sw_macro_error.txt) {
   Move-Item -LiteralPath .\sw_macro_error.txt -Destination ('.\sw_macro_error_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.txt')
  }
 }
 Add-Type -Path .\sw_automation.cs -ReferencedAssemblies $refs
 [LinkAutomation]::Run($PSScriptRoot, $Mode)
 if ($Mode -eq 'macro') {
  $p=Join-Path $PSScriptRoot 'sw_massprops.txt'
  $text=[Text.Encoding]::Default.GetString([IO.File]::ReadAllBytes($p))
  [IO.File]::WriteAllText($p,$text,(New-Object Text.UTF8Encoding($true)))
 }
 Add-Content .\LOG.md "Strongly typed SolidWorks command returned normally."
} catch { $_ | Out-String; Add-Content .\LOG.md "SolidWorks error: $($_.Exception.Message)"; exit 1 }
