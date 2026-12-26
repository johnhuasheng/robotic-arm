param(
 [Parameter(Mandatory=$true)][ValidateSet('hash','deps','open','views','hide','section','unsection','close','axes','show')][string]$Mode,
 [ValidateSet('robotopia','R350')][string]$Model='robotopia',
 [string]$Arg1='',[string]$Arg2='',[string]$Arg3=''
)
# 只读分析参考模型：必须用 Windows PowerShell 5.1 (powershell.exe) 运行；本文件为 UTF-8 BOM。
$ErrorActionPreference='Stop'
$out=Split-Path $PSScriptRoot -Parent
$root=(Resolve-Path (Join-Path $out '..\..\..')).Path
$files=@{
 robotopia=Join-Path $root '六轴机械臂\6 axis robot\robotopia.SLDASM'
 R350=Join-Path $root '六轴工业机器人Vika-350\六轴工业机器人Vika-350（内部传动结构完整）\R-350.SLDASM'
}
$refDirs=@((Join-Path $root '六轴机械臂'),(Join-Path $root '六轴工业机器人Vika-350'))
$log=Join-Path $out 'LOG.md'
function L([string]$s){ [IO.File]::AppendAllText($log,"$s`r`n",(New-Object Text.UTF8Encoding($true))) }
$file=$files[$Model]
$sub=Join-Path $out $Model
if(-not (Test-Path $sub)){ New-Item -ItemType Directory $sub | Out-Null }
L ("`r`n["+(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')+"] powershell.exe -File tools\run_inspect.ps1 -Mode $Mode -Model $Model -Arg1 '$Arg1' -Arg2 '$Arg2' -Arg3 '$Arg3'")
try{
 if($Mode -eq 'hash'){
  # Arg1 = output csv name. FileShare.ReadWrite so files held by SolidWorks can still be hashed read-only.
  $sha=[Security.Cryptography.SHA256]::Create(); $rows=@()
  foreach($d in $refDirs){ foreach($f in Get-ChildItem -LiteralPath $d -Recurse -File -Force){
   $fs=New-Object IO.FileStream($f.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
   try{ $h=-join ($sha.ComputeHash($fs) | ForEach-Object { $_.ToString('x2') }) } finally { $fs.Dispose() }
   $rows+=[pscustomobject]@{path=$f.FullName.Substring($root.Length+1);bytes=$f.Length;lastWrite=$f.LastWriteTime.ToString('s');sha256=$h}
  }}
  $csv=Join-Path $out $Arg1
  $rows | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
  L "hash: $($rows.Count) files -> $Arg1"
  Write-Output "hashed $($rows.Count) files"
  return
 }
 $refs=@('C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.sldworks.dll','C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.swconst.dll')
 foreach($r in $refs){[void][Reflection.Assembly]::LoadFrom($r)}
 if(-not ('RefInspect' -as [type])){ Add-Type -Path (Join-Path $PSScriptRoot 'ref_inspect.cs') -ReferencedAssemblies $refs }
 switch($Mode){
  'deps'      { [RefInspect]::Deps($file,(Join-Path $sub "$($Model)_dependencies.txt")); $r='deps written' }
  'open'      { [RefInspect]::OpenInspect($file,$sub,$Model); $r=[IO.File]::ReadAllText((Join-Path $sub "$($Model)_open_report.txt")) }
  'views'     { $r=[RefInspect]::Views($file,$sub,$Model,$Arg1) }
  'hide'      { $r=[RefInspect]::Hide($file,$Arg1) }
  'section'   { $sp=$Arg3.Split(':'); $r=[RefInspect]::Section($file,[int]$Arg1,[double]$Arg2,[bool]::Parse($sp[0]),[double]$(if($sp.Count -gt 1){$sp[1]}else{0})) }
  'show'      { $r=[RefInspect]::Show($file,$Arg1) }
  'unsection' { $r=[RefInspect]::RemoveSection($file) }
  'close'     { $r=[RefInspect]::Close($file) }
  'axes'      { [RefInspect]::Axes($file,$Arg1,(Join-Path $sub "$($Model)_$Arg2.csv")); $r="axes -> $($Model)_$Arg2.csv" }
 }
 L ("result: "+($r -replace "`r?`n","; "))
 Write-Output $r
}catch{ L ("ERROR: "+($_ | Out-String)); throw }
