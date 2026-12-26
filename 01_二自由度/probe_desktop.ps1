$ErrorActionPreference='Stop'
try {
 $m=[Runtime.InteropServices.Marshal]::GetActiveObject('Matlab.Application')
 $m.Execute("disp(version); disp(methods('sm.gui.internal.MechanicsExplorer'));")
} catch { $_ | Out-String; exit 1 }
