$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$before=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'stage1_integrity_before.json') -Raw | ConvertFrom-Json
$allowed=@('01_二自由度/mechanics_explorer.png','01_二自由度/mechanics_explorer_source.jpg')
$after=@();$changed=@()
foreach($r in $before){
 $s=[IO.FileStream]::new((Join-Path $root $r.path),[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
 try{$sha=[Security.Cryptography.SHA256]::Create();$hash=[BitConverter]::ToString($sha.ComputeHash($s)).Replace('-','');$sha.Dispose()}finally{$s.Dispose()}
 $same=$hash -eq $r.sha256
 $after+=@{path=$r.path;sha256_before=$r.sha256;sha256_after=$hash;identical=$same}
 if(-not $same){$changed+=$r.path;if($r.path -notin $allowed){throw "Read-only source changed: $($r.path)"}}
}
if($changed.Count -ne 2){throw "Expected only screenshot pair changed; actual $($changed.Count)"}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'stage1_integrity_after.json'),($after|ConvertTo-Json),[Text.UTF8Encoding]::new($true))
$report="SOURCE_INTEGRITY=PASS`r`nTracked phase1 files=$($before.Count)`r`nExactly preserved=$($before.Count-2)`r`nOnly changed=$($changed -join ', ')`r`n"
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'source_integrity.txt'),$report,[Text.UTF8Encoding]::new($true))
Write-Output $report
