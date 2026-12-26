# Writes 六轴机械臂实验台.html: index.html (the published page, which gets its document skeleton at publish time)
# wrapped in its own doctype/head so it can be opened straight from disk next to the assets folder.
$w = $PSScriptRoot
$t = [IO.File]::ReadAllText((Join-Path $w 'index.html'), [Text.Encoding]::UTF8)
$head = "<!doctype html>`n<html lang=`"zh-CN`">`n<head>`n<meta charset=`"utf-8`">`n<meta name=`"viewport`" content=`"width=device-width, initial-scale=1, viewport-fit=cover`">`n" +
        "<style>body{margin:0}[hidden]{display:none!important}</style>`n</head>`n<body>`n"
[IO.File]::WriteAllText((Join-Path $w ([string][char]0x516D + [char]0x8F74 + [char]0x673A + [char]0x68B0 + [char]0x81C2 + [char]0x5B9E + [char]0x9A8C + [char]0x53F0 + '.html')), $head + $t + "`n</body>`n</html>`n", (New-Object Text.UTF8Encoding($false)))
'local page written'
