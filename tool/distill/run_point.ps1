# Studio side: one curve point, detached from the SSH session. Log in distill\logs\<tag>.log; distill\runs\<tag>\metrics.json when done.
param([string]$Model, [int]$N, [double]$Epochs, [string]$Tag, [string]$Extra = "")
$d = "$env:USERPROFILE\distill"; New-Item -ItemType Directory -Force "$d\logs" | Out-Null
$env:PYTHONPATH = "$env:USERPROFILE\.unsloth\studio\unsloth_studio\Lib\site-packages"
$env:PYTHONIOENCODING = "utf-8"; $env:PYTHONUNBUFFERED = "1"
$py = "$env:USERPROFILE\AppData\Roaming\uv\python\cpython-3.13.15-windows-x86_64-none\python.exe"
Remove-Item -Recurse -Force "$d\runs\$Tag" -ErrorAction SilentlyContinue
$args2 = @("$d\train_eval.py", "--model", $Model, "--n", $N, "--epochs", $Epochs, "--tag", $Tag) + ($Extra -split " " | Where-Object { $_ })
# WMI Create: the process is not in the SSH session's job object, so it survives the logout. A .bat carries the env.
$line = "`"$py`" " + (($args2 | ForEach-Object { "`"$_`"" }) -join " ")
Set-Content -Encoding ascii "$d\logs\$Tag.bat" @("@echo off", "set PYTHONPATH=$env:PYTHONPATH", "set PYTHONIOENCODING=utf-8", "set PYTHONUNBUFFERED=1", "$line > `"$d\logs\$Tag.log`" 2> `"$d\logs\$Tag.err`"")
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = "cmd /c `"$d\logs\$Tag.bat`""; CurrentDirectory = $d }
"started pid $($r.ProcessId) rc $($r.ReturnValue)"
