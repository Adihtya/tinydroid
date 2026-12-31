set -u; cd "$(dirname "$0")/.."; o=target/m; mkdir -p $o; sw_vers | tr '\n' ' '; uname -m
P=8081; K="before after"
for k in $K; do sed "s/8080/$P/g" measure/$k.swift > $o/$k.swift; (xcrun swiftc -O $o/$k.swift -o $o/$k 2> $o/$k.err; grep -E 'error|warning' $o/$k.err) & P=$((P + 1)); done
xcrun swiftc -O measure/id.swift -o $o/id 2> $o/id.err || cat $o/id.err
for i in $(seq 90); do [ -x $o/before ] && [ -x $o/after ] && break; sleep 0.5; done; sleep 1; $o/after --test
P=8081; for k in $K; do python3 measure/feed.py $P $o/$k.px loud 1080 2400 60 25 > $o/$k.feed 2>&1 & P=$((P + 1)); done; sleep 3
for k in $K; do TINYDROID_FRAME=$PWD/$o/$k.px $o/$k > $o/$k.log 2>&1 & echo $! > $o/$k.pid; done
for s in 6 7 7; do sleep $s; for k in $K; do echo "$SECONDS s $k: $(sudo footprint $(cat $o/$k.pid) 2>&1 | grep -m1 -i 'footprint:' | sed 's/.*Foot/Foot/') cpu $(ps -o time= -p $(cat $o/$k.pid))"; done; done
for k in $K; do echo "== $k =="; sudo footprint $(cat $o/$k.pid) 2>&1 | grep -E 'KB|MB' | head -7; done
for i in $(seq 40); do grep -q done $o/before.feed && grep -q done $o/after.feed && break; sleep 0.5; done; sleep 2
for k in $K; do screencapture -x -o -l $($o/id $(cat $o/$k.pid) | head -1) $o/$k.png; sips -s format bmp $o/$k.png --out $o/$k.bmp > /dev/null; done
python3 - <<'P'
import struct
def bmp(p):
    d = open(p, "rb").read(); at, = struct.unpack_from("<I", d, 10); w, h = struct.unpack_from("<ii", d, 18); b, = struct.unpack_from("<H", d, 28); line = (w * b // 8 + 3) & ~3
    return w, abs(h), lambda x, y: d[at + (h - 1 - y if h > 0 else y) * line + x * b // 8:][:3]
a, b = bmp("target/m/before.bmp"), bmp("target/m/after.bmp"); print("sizes", a[:2], b[:2])
n = far = most = 0
for y in range(40, min(a[1], b[1])):
    for x in range(min(a[0], b[0])):
        e = max(abs(p - q) for p, q in zip(a[2](x, y), b[2](x, y))); n += 1; far += e > 24; most = max(most, e)
for y in range(20, a[1], a[1] // 12): print(y, *(f(x, y).hex() for x in (a[0] // 8, a[0] // 3, a[0] * 3 // 4) for f in (a[2], b[2])))
print("dots", n, "different by more than 24:", far, "most", most)
P
for k in $K; do sips -Z 400 -s format jpeg -s formatOptions 40 $o/$k.png --out $o/$k.jpg > /dev/null; echo "JPG $k $(base64 < $o/$k.jpg | tr -d "\n" | fold -w 150 | sed "s/^/B64 $k /")"; done
cat $o/*.feed | grep -v ready; tail -qn 2 $o/*.log; kill $(cat $o/*.pid) 2>/dev/null; exit 0
