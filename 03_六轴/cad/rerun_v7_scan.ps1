# M6 bore change (v7): S3 self-collision acceptance rescan in SolidWorks. Keeps the v6 scan results for comparison,
# then bodyscan validation (69 poses, compared with IDM) and verify (6000 independent poses). Run with powershell.exe 5.1.
$dir = $PSScriptRoot; Set-Location $dir
$st = Join-Path $dir 'rerun_v7_scan_status.txt'
Set-Content -Path $st -Value ("start " + (Get-Date -Format 's'))
Copy-Item bodyscan_validation.csv bodyscan_validation_v6.csv -Force
Copy-Item bodyscan_verify.csv bodyscan_verify_v6.csv -Force
foreach ($t in @(@('validation', 'bodyscan_validation_poses.csv'), @('verify', '..\kinematics\results\selfcol_verify_poses.csv'))) {
  $out = Join-Path $dir ("logs\bodyscan_{0}_v7_console.txt" -f $t[0])
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir 'run_cad.ps1') -Mode bodyscan -Arg1 $t[1] -Arg2 $t[0] *> $out
  $code = $LASTEXITCODE
  Add-Content -Path $st -Value ("{0} bodyscan {1} exit={2}" -f (Get-Date -Format 'HH:mm:ss'), $t[0], $code)
  if ($code -ne 0) { exit 1 }
}
exit 0
