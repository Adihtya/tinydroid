set -u; cd "$(dirname "$0")/.."; o=target/m; mkdir -p $o; sw_vers | tr '\n' ' '; uname -m
system_profiler SPDisplaysDataType 2>/dev/null | grep -E 'Resolution|Retina|UI Looks'
K="tall:1080:2400:60 wide:1920:1080:60 fast:1080:2400:120"; P=8081
for x in $K; do IFS=: read k w h r <<< "$x"; sed "s/8080/$P/g" tools/IntelWindow.swift > $o/$k.swift; (xcrun swiftc -O $o/$k.swift -o $o/$k 2> $o/$k.err || tail -5 $o/$k.err) & python3 measure/feed.py $P $o/$k.px loud $w $h $r > $o/$k.feed 2>&1 & P=$((P + 1)); done
xcrun swiftc -O measure/small.swift -o $o/small 2> $o/small.err || tail -5 $o/small.err
for x in $K; do k=${x%%:*}; for i in $(seq 60); do [ -x $o/$k ] && grep -q ready $o/$k.feed && break; sleep 0.5; done; done; sleep 1
for x in $K; do k=${x%%:*}; TINYDROID_FRAME=$PWD/$o/$k.px $o/$k > $o/$k.log 2>&1 & echo $! > $o/$k.pid; done
$o/small $o/tall.px 1080 2400 > $o/small.log 2>&1 & echo $! > $o/small.pid
for s in 6 12 12; do sleep $s; for k in tall wide fast small; do echo "$SECONDS s $k: $(sudo footprint $(cat $o/$k.pid) 2>&1 | grep -m1 -i 'footprint:') rss $(ps -o rss= -p $(cat $o/$k.pid)) KB"; done; done
for k in tall small; do echo "== $k =="; sudo footprint $(cat $o/$k.pid) 2>&1 | grep -E 'KB|MB' | head -14; done
tail -qn 1 $o/*.feed; kill $(cat $o/*.pid) 2>/dev/null; exit 0
