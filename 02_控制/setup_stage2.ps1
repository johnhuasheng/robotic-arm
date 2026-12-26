$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root
$stage1=Join-Path $root '01_二自由度'
$backup=Join-Path $PSScriptRoot 'stage1_screenshot_backup'
if(Test-Path -LiteralPath $backup){throw 'Backup exists; do not overwrite'}
New-Item -ItemType Directory -Path $backup | Out-Null
foreach($name in @('mechanics_explorer.png','mechanics_explorer_source.jpg')) {
 Copy-Item -LiteralPath (Join-Path $stage1 $name) -Destination $backup
}
$rows=@()
$files=git -c core.quotepath=false ls-files -- '01_二自由度'
foreach($rel in $files){
 $path=Join-Path $root $rel
 $stream=[IO.FileStream]::new($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
 try{$sha=[Security.Cryptography.SHA256]::Create();$hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','');$sha.Dispose()}finally{$stream.Dispose()}
 $rows+=@{path=$rel;sha256=$hash}
}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'stage1_integrity_before.json'),($rows|ConvertTo-Json),[Text.UTF8Encoding]::new($true))
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'LOG.md'),"# 阶段2控制运行日志`n`nSetup: old phase1 screenshot pair backed up; all tracked phase1 files SHA256 recorded. No phase1 source/model/parameter edits allowed.`n",[Text.UTF8Encoding]::new($true))
Write-Output ('SETUP_PASS tracked_phase1_files='+$rows.Count)
