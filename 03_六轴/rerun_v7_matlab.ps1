# M6 bore change (v7): downstream MATLAB chain on the rebuilt CAD mass properties and STEP files.
# Each step runs matlab -batch in its own folder, writes logs\<step>_v7_console.txt there and stops at the first non-zero exit.
$root = $PSScriptRoot; $ml = 'C:\MATLAB\MATLAB2024b\bin\matlab.exe'
$st = Join-Path $root 'rerun_v7_matlab_status.txt'
Set-Content -Path $st -Value ("start " + (Get-Date -Format 's'))
$steps = @(
  @('kinematics', 'run_3b_dynamics'), @('kinematics', 'm5_table_scan'),
  @('simscape', 'build_arm6'), @('simscape', 'verify_arm6'),
  @('control', 'build_ctrl_model'), @('control', 'run_3e'),
  @('control', 'build_ctrl4_model'), @('control', 'run_3e4'), @('control', 'run_3e5'),
  @('kinematics', 'm6_sizing'), @('kinematics', 'm6_candidates'))
foreach ($s in $steps) {
  $d = Join-Path $root $s[0]; $out = Join-Path $d ('logs\' + $s[1] + '_v7_console.txt')
  & $ml -batch ("cd('{0}'); {1}" -f $d, $s[1]) *> $out
  $code = $LASTEXITCODE
  Add-Content -Path $st -Value ("{0} {1}/{2} exit={3}" -f (Get-Date -Format 'HH:mm:ss'), $s[0], $s[1], $code)
  if ($code -ne 0) { exit 1 }
}
exit 0
