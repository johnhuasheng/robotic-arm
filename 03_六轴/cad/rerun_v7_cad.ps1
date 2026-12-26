# M6 bore change (v7): in-place rebuild of all parts, assembly, interference checks, section view, soft-limit check list.
# Each step writes logs\<tag>_console.txt; the chain stops at the first non-zero exit code. Run with powershell.exe 5.1.
$dir = $PSScriptRoot; Set-Location $dir
function Step([string]$tag, [string[]]$a) {
  $out = Join-Path $dir ('logs\' + $tag + '_console.txt')
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir 'run_cad.ps1') @a *> $out
  $code = $LASTEXITCODE
  Add-Content -Path (Join-Path $dir 'rerun_v7_status.txt') -Value ("{0} {1} exit={2}" -f (Get-Date -Format 'HH:mm:ss'), $tag, $code)
  return $code
}
Set-Content -Path (Join-Path $dir 'rerun_v7_status.txt') -Value ("start " + (Get-Date -Format 's'))
if ((Step 'parts_v7' @('-Mode', 'parts')) -ne 0) { exit 1 }
if ((Step 'assembly_v7' @('-Mode', 'assembly')) -ne 0) { exit 2 }
if ((Step 'check_v7' @('-Mode', 'check', '-Arg1', 'all')) -ne 0) { exit 3 }
if ((Step 'section_v7' @('-Mode', 'section')) -ne 0) { exit 4 }
if ((Step 'checklist_softlimit_v7' @('-Mode', 'checklist', '-Arg1', '..\kinematics\results\soft_limit_cad_poses.csv', '-Arg2', 'softlimit')) -ne 0) { exit 5 }
exit 0
