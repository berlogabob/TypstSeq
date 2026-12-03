# Studio: merge adapter -> HF 16-bit -> GGUF f16 -> Q4_K_M. Usage: merge_gguf.ps1 <tag>   (detached log: distill\logs\<tag>-gguf.log)
param([string]$Tag)
$d = "$env:USERPROFILE\distill"; $run = "$d\runs\$Tag"
$env:PYTHONPATH = "$env:USERPROFILE\.unsloth\studio\unsloth_studio\Lib\site-packages"; $env:PYTHONIOENCODING = "utf-8"; $env:PYTHONUNBUFFERED = "1"
$py = "$env:USERPROFILE\AppData\Roaming\uv\python\cpython-3.13.15-windows-x86_64-none\python.exe"
$ll = "$env:USERPROFILE\.unsloth\llama.cpp"
& $py "$d\merge.py" $Tag
& $py "$ll\convert_hf_to_gguf.py" "$run\merged" --outtype f16 --outfile "$run\$Tag-f16.gguf"
& "$ll\build\bin\Release\llama-quantize.exe" "$run\$Tag-f16.gguf" "$run\$Tag-Q4_K_M.gguf" Q4_K_M
Remove-Item "$run\$Tag-f16.gguf" -ErrorAction SilentlyContinue
"GGUF DONE"; Get-Item "$run\$Tag-Q4_K_M.gguf" | Select Length
