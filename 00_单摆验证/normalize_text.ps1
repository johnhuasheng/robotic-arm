$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$strict = New-Object Text.UTF8Encoding($false,$true)
$utf8bom = New-Object Text.UTF8Encoding($true)
$ansi = [Text.Encoding]::GetEncoding(936)
# Previous PowerShell 5.1/VB Print statements appended CP936 lines to UTF-8.
# Decode each original byte line strictly and fall back to CP936 only if needed.
$bytes = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'LOG.md'))
$lines = New-Object 'System.Collections.Generic.List[string]'
$start = 0
for ($i=0; $i -le $bytes.Length; $i++) {
 if ($i -eq $bytes.Length -or $bytes[$i] -eq 10) {
  $n=$i-$start
  if ($n -gt 0) {
   try { $line=$strict.GetString($bytes,$start,$n) }
   catch { $line=$ansi.GetString($bytes,$start,$n) }
  } else { $line='' }
  $lines.Add($line.TrimEnd([char]13))
  $start=$i+1
 }
}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'LOG.md'),($lines -join "`n"),$utf8bom)
foreach($name in @('sw_massprops.txt','sw_macro_error_run2.txt')) {
 $path=Join-Path $PSScriptRoot $name
 if (Test-Path -LiteralPath $path) {
  $b=[IO.File]::ReadAllBytes($path)
  try { $s=$strict.GetString($b) } catch { $s=$ansi.GetString($b) }
  [IO.File]::WriteAllText($path,$s,$utf8bom)
 }
}
Add-Content .\LOG.md "Text encoding normalized to UTF-8 BOM; original lines preserved."
