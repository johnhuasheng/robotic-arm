$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$archive=Join-Path $root '00_单摆验证'
if(Test-Path -LiteralPath $archive){throw 'Archive already exists; refusing to merge'}
$target=[IO.Path]::GetFullPath($archive)
if((Split-Path -Parent $target) -ne [IO.Path]::GetFullPath($root)){throw 'Unexpected target'}
Add-Content (Join-Path $root 'LOG.md') "`nMigration initial helper failed under PowerShell 7: Marshal.GetActiveObject unavailable and missing Console assembly. Retrying under Windows PowerShell 5.1. Command: powershell -NoProfile -ExecutionPolicy Bypass -File .\01_...\organize.ps1"
$refs=@('C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.sldworks.dll','C:\SW2025\SW\SOLIDWORKS\SolidWorks.Interop.swconst.dll')
foreach($r in $refs){[void][Reflection.Assembly]::LoadFrom($r)}
$src=@'
using System; using System.Runtime.InteropServices; using SolidWorks.Interop.sldworks;
public static class CloseForMigration { public static void Run(string path) { ISldWorks s; try{s=(ISldWorks)Marshal.GetActiveObject("SldWorks.Application");}catch{return;} IModelDoc2 d=(IModelDoc2)s.GetOpenDocumentByName(path); if(d!=null) { if(d.GetSaveFlag()) throw new Exception("Unsaved changes: do not move"); s.CloseDoc(d.GetTitle()); Console.WriteLine("Closed unchanged link.SLDPRT for authorized migration"); } } }
'@
Add-Type -TypeDefinition $src -ReferencedAssemblies $refs
[CloseForMigration]::Run((Join-Path $root 'link.SLDPRT'))
New-Item -ItemType Directory -Path $archive | Out-Null
$entries=Get-ChildItem -LiteralPath $root -Force | Where-Object {$_.Name -notin @('.git','.gitignore','AGENTS.md','01_二自由度','00_单摆验证')}
$names=@($entries | ForEach-Object Name)
foreach($e in $entries){Move-Item -LiteralPath $e.FullName -Destination $archive}
$names | ConvertTo-Json | Set-Content (Join-Path $PSScriptRoot 'migration_manifest.json') -Encoding UTF8
$text=@"
# 阶段1运行日志

基线提交：cf12c82（单摆全部文件）。原始日志现位于 00_单摆验证/LOG.md。
Git 已安装；基线命令 git init / git add --all / git commit 已成功。Git 提示现有换行配置将 LF 转为 CRLF，未修改 Git 配置。
迁移命令：powershell -NoProfile -ExecutionPolicy Bypass -File .\01_二自由度\organize.ps1。
迁移前关闭了无未保存修改的 link.SLDPRT；所有原单摆文件和 validation_run2 已移入 00_单摆验证。
完整移动名单见 01_二自由度/migration_manifest.json。根目录仅保留Git元数据、规则和阶段总日志。
PowerShell7辅助命令编译失败已记录于原日志；Windows PowerShell5.1重试成功。
本阶段文件只写入01_二自由度；根目录例外为用户明确要求的AGENTS.md、Git元数据及本日志。
"@
[IO.File]::WriteAllText((Join-Path $root 'LOG.md'),$text,(New-Object Text.UTF8Encoding($true)))
Write-Output ('Moved original entries: '+$entries.Count)
