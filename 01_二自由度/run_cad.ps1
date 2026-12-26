param([string]$Mode='parts')
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$log=Join-Path $PSScriptRoot 'LOG.md'
Add-Content $log "`nCommand: powershell -NoProfile -ExecutionPolicy Bypass -File run_cad.ps1 -Mode $Mode"
$refs=@('C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.sldworks.dll','C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.swconst.dll')
foreach($r in $refs){[void][Reflection.Assembly]::LoadFrom($r)}
try {
 if($Mode -eq 'parts'){
  if(Test-Path .\cad_error.txt){Move-Item .\cad_error.txt ('.\cad_error_'+(Get-Date -Format yyyyMMdd_HHmmss)+'.txt')}
  $source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'ArmParts.bas'))
  [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'ArmParts.swb'),$source,[Text.Encoding]::Default)
 }
 Add-Type -Path .\cad_automation.cs -ReferencedAssemblies $refs
 [ArmCad]::Run($PSScriptRoot,$Mode)
 Add-Content $log 'CAD command returned normally.'
}catch{Add-Content $log ($_ | Out-String); throw}
