set -u; cd "$(dirname "$0")/.."; o=target/m; mkdir -p $o; sw_vers | tr '\n' ' '; uname -m
i=0; for k in still moving loud; do p=$((8081 + i)); i=$((i + 1)); sed "s/8080/$p/g" tools/IntelWindow.swift > $o/$k.swift; (xcrun swiftc -O $o/$k.swift -o $o/$k 2> $o/$k.err || tail -5 $o/$k.err) & done
(xcrun swiftc -O measure/small.swift -o $o/small 2> $o/small.err || tail -5 $o/small.err) & wait
i=0; for k in still moving loud; do p=$((8081 + i)); i=$((i + 1)); python3 measure/feed.py $p $o/$k.px $k > $o/$k.feed 2>&1 & done; sleep 2
for k in still moving loud; do TINYDROID_FRAME=$PWD/$o/$k.px $o/$k > $o/$k.log 2>&1 & echo $! > $o/$k.pid; done
$o/small $o/moving.px > $o/small.log 2>&1 & echo $! > $o/small.pid
t=0; for s in 5 15 25; do sleep $s; t=$((t + s)); for k in still moving loud small; do echo "$t s $k: $(sudo footprint $(cat $o/$k.pid) 2>&1 | grep -m1 -i 'footprint:')"; done; done
screencapture -x $o/screen.png 2>/dev/null && ls -l $o/screen.png
for k in moving loud small; do echo "== $k =="; sudo footprint $(cat $o/$k.pid) 2>&1 | head -30; sudo vmmap -summary $(cat $o/$k.pid) 2>/dev/null | grep -A28 'REGION TYPE' | head -34; tail -3 $o/$k.log; done
tail -n 2 $o/*.feed; kill $(cat $o/*.pid) 2>/dev/null; exit 0
