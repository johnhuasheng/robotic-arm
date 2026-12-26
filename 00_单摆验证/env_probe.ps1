$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'LOG.md'
Add-Content $log "`n### env_probe.ps1`n命令：powershell -NoProfile -ExecutionPolicy Bypass -File .\env_probe.ps1`n只读连接/启动 SolidWorks COM；不改变软件设置。"
try {
  try { $sw = [Runtime.InteropServices.Marshal]::GetActiveObject('SldWorks.Application') }
  catch { $sw = New-Object -ComObject SldWorks.Application }
  $sw.Visible = $true
  "COM_CONNECTED revision=$($sw.RevisionNumber())"
  "Template=$($sw.GetUserPreferenceStringValue(1))"
  "Materials=$($sw.GetMaterialDatabases() -join ';')"
  $sw | Get-Member -Name '*Macro*' | Out-String
} catch { $_ | Out-String; Add-Content $log "COM 探测异常：$($_.Exception.Message)"; exit 1 }
