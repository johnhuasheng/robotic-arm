$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$archive=Join-Path $PSScriptRoot 'validation_STEP_inertia'
$resolved=[IO.Path]::GetFullPath($archive)
if((Split-Path -Parent $resolved) -ne [IO.Path]::GetFullPath($PSScriptRoot)){throw 'Invalid archive target'}
if(Test-Path -LiteralPath $archive){throw 'Archive exists; refusing to overwrite'}
Add-Content .\LOG.md "`nCommand: powershell -NoProfile -ExecutionPolicy Bypass -File archive_step_inertia.ps1; move old STEP-derived A/B results; copy model/scripts/reference inputs."
New-Item -ItemType Directory -Path $archive | Out-Null
$move=@('validation_A_data.mat','validation_A_gravity.png','validation_B_data.mat','validation_B_energy.png','results_stage1.txt','dynamics_run1.txt','failure_diagnosis.txt','failure_diagnosis_run.txt')
$copy=@('arm2.slx','build_arm2.m','verify_dynamics.m','arm_parameters.m','arm_terms.m','arm_ode.m','massprops_table.csv','diagnose_saved_data.m','README_STAGE1.md','upper_arm.STEP','forearm.STEP','kinematics_results.txt')
$manifest=@()
foreach($n in $move){$p=Join-Path $PSScriptRoot $n;if(!(Test-Path -LiteralPath $p)){throw "Missing $n"};$h=(Get-FileHash -LiteralPath $p).Hash;Move-Item -LiteralPath $p -Destination $archive;$manifest+=@{path=$n;action='moved';sha256=$h}}
foreach($n in $copy){$p=Join-Path $PSScriptRoot $n;$h=(Get-FileHash -LiteralPath $p).Hash;Copy-Item -LiteralPath $p -Destination $archive;$manifest+=@{path=$n;action='copied';sha256=$h}}
$manifest | ConvertTo-Json | Set-Content (Join-Path $archive 'manifest.json') -Encoding UTF8
foreach($item in $manifest){if((Get-FileHash -LiteralPath (Join-Path $archive $item.path)).Hash -ne $item.sha256){throw 'Archive hash mismatch'}}
Add-Content .\LOG.md ('STEP archive SHA256 verified; entries='+$manifest.Count)
Write-Output ('ARCHIVE_STATUS=PASS; entries='+$manifest.Count)
