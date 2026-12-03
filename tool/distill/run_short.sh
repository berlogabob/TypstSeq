#!/system/bin/sh
# D4: each short-prompt E10 day through llama-completion, no grammar (same as the Studio eval); timing + peak RSS.
cd /data/local/tmp/gemma
chmod +x llama-completion
mkdir -p out
for sys in days/*.sys.txt; do
  d=${sys%.sys.txt}; day=${d#days/}
  ./llama-completion -m model.gguf -sysf $sys -f $d.user.txt --jinja -st -no-cnv \
    --reasoning-budget 0 -n 1200 -c 8192 -t 4 --temp 0 \
    --no-display-prompt > out/$day.json 2> out/$day.log &
  pid=$!; peak=0
  while kill -0 $pid 2>/dev/null; do
    r=$(grep VmRSS /proc/$pid/status 2>/dev/null | tr -s ' ' | cut -d' ' -f2)
    [ -n "$r" ] && [ "$r" -gt "$peak" ] && peak=$r
    sleep 1
  done
  echo "$day peak_rss_kb=$peak" >> out/rss.txt
done
echo ALLDONE >> out/rss.txt
