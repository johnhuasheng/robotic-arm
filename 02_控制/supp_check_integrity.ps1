$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$ReportSuffix='_final_v2'
$before=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'supp_integrity_before.json') -Raw | ConvertFrom-Json
$allowed=@('02_控制/CONTROL.md','02_控制/LOG.md');$changed=@();$after=@()
foreach($r in $before){
 $s=[IO.FileStream]::new((Join-Path $root $r.path),'Open','Read','ReadWrite')
 try{$sha=[Security.Cryptography.SHA256]::Create();$h=[BitConverter]::ToString($sha.ComputeHash($s)).Replace('-','');$sha.Dispose()}finally{$s.Dispose()}
 $same=$h -eq $r.sha256
 $after+=@{path=$r.path;sha256_before=$r.sha256;sha256_after=$h;identical=$same}
 if(-not $same){$changed+=$r.path;if($r.path -notin $allowed){throw "Existing file changed unexpectedly: $($r.path)"}}
}
if($changed.Count -ne 2){throw 'Expected only CONTROL.md and stage2 LOG.md appended'}
$current=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'CONTROL.md'))
$original=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'CONTROL_before_supp.md'))
if(-not $current.StartsWith($original,[StringComparison]::Ordinal)){throw 'CONTROL original contents were modified'}
$dest=Join-Path $PSScriptRoot ('supp_integrity_after'+$ReportSuffix+'.json')
if(Test-Path -LiteralPath $dest){throw 'Preserve existing integrity report'}
[IO.File]::WriteAllText($dest,($after|ConvertTo-Json),[Text.UTF8Encoding]::new($true))
$report="SUPPLEMENT_SOURCE_INTEGRITY=PASS`r`nBaseline files=$($before.Count)`r`nIdentical=$($before.Count-2)`r`nOnly changed=$($changed -join ', ')`r`nCONTROL original prefix preserved exactly as text.`r`n"
[IO.File]::WriteAllText((Join-Path $PSScriptRoot ('supp_integrity_status'+$ReportSuffix+'.txt')),$report,[Text.UTF8Encoding]::new($true))
Write-Output $report
