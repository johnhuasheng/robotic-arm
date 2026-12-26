param([Parameter(Mandatory=$true)][ValidateSet('parts','assembly','check','section','checklist','bodyscan','render','glb','glbsaved','glbparts','glbweb','drawing')][string]$Mode, [string]$Arg1='', [string]$Arg2='')
# Run with Windows PowerShell 5.1: powershell.exe -NoProfile -ExecutionPolicy Bypass -File run_cad.ps1 -Mode parts
$ErrorActionPreference = 'Stop'
$dir = $PSScriptRoot
$log = Join-Path $dir 'cad_run_log.txt'
function L([string]$s) { [IO.File]::AppendAllText($log, "$s`r`n", (New-Object Text.UTF8Encoding($true))) }
L ("[" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + "] run_cad.ps1 -Mode $Mode -Arg1 '$Arg1'")
$refs = @('C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.sldworks.dll', 'C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.swconst.dll')
foreach ($r in $refs) { [void][Reflection.Assembly]::LoadFrom($r) }
try {
  Add-Type -Path (Join-Path $dir 'Prim.cs'), (Join-Path $dir 'Robot6.cs'), (Join-Path $dir 'Asm6.cs'), (Join-Path $dir 'Draw6.cs') -ReferencedAssemblies ($refs + 'System.Xml')
  switch ($Mode) {
    'parts'    { if ($Arg1) { $out = [IO.Path]::GetFullPath((Join-Path $dir $Arg1)); [Robot6]::BuildParts($out, $Arg2); $r = "parts built in $out ($Arg2)" } else { [Robot6]::BuildParts($dir); $r = 'parts built' } }   # -Arg1 staging subfolder -Arg2 part list
    'assembly' { $r = [Asm6]::Build($dir) }
    'check'    { $r = [Asm6]::Check($dir, $Arg1) }
    'section'  { $r = [Asm6]::Section($dir) }
    'checklist' { $r = [Asm6]::CheckList($dir, (Resolve-Path $Arg1).Path, $Arg2) }   # -Arg1 poses.csv -Arg2 tag
    'bodyscan'  { $r = [Asm6]::BodyScan($dir, (Resolve-Path $Arg1).Path, $Arg2) }    # -Arg1 poses.csv -Arg2 tag
    'render'    { $r = [Asm6]::Render($dir, $Arg1, $Arg2) }                          # -Arg1 scene .p2s relative to the SW scenes folder -Arg2 tag
    'glb'       { $r = [Asm6]::ExportGlb($dir, $Arg1, $Arg2) }                       # -Arg1 tag -Arg2 "q1 q2 q3 q4 q5 q6" (deg)
    'glbsaved'  { $r = [Asm6]::ExportGlbAsSaved($dir, [IO.Path]::GetFullPath((Join-Path $dir $Arg1))) }   # -Arg1 output .glb (relative to cad); read only
    'glbparts'  { $r = $s = $Arg2.Split('|'); [Asm6]::ExportPartsGlb([IO.Path]::GetFullPath((Join-Path $dir $s[0])), $s[1], [IO.Path]::GetFullPath((Join-Path $dir $Arg1))) }   # -Arg1 output folder -Arg2 'part folder|list' (relative to cad); read only
    'glbweb'    { $r = [Asm6]::ExportWebGlb($dir, $Arg2, [IO.Path]::GetFullPath((Join-Path $dir $Arg1))) }   # -Arg1 output .glb -Arg2 part list (paths relative to cad); temporary assembly, nothing saved
    'drawing'   { $r = [Draw6]::Run($dir, $Arg1) }                                   # 3f GB drawings; -Arg1 optional list: ga,upper_arm,forearm,flange
  }
  L ("result: " + ($r -replace "`r?`n", '; '))
  Write-Output $r
} catch { L ("ERROR: " + ($_ | Out-String)); throw }
