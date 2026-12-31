# Again and again a new window: does the picture that was sent last stand in it, half a second, two and four seconds later?
set -u; cd "$(dirname "$0")/.."; o=target/m; mkdir -p $o; sw_vers | tr '\n' ' '; uname -m
P=8081; K="before after"
for k in $K; do sed "s/8080/$P/g" measure/$k.swift > $o/$k.swift; xcrun swiftc -O $o/$k.swift -o $o/$k 2> $o/$k.err & P=$((P + 1)); done
xcrun swiftc -O measure/id.swift -o $o/id & wait
for n in 1 2 3 4 5 6; do
  P=8081; for k in $K; do rm -f $o/$k.px; python3 measure/feed.py $P $o/$k.px loud 1080 2400 60 2 > $o/$k.feed 2>&1 & echo $! > $o/$k.fp; P=$((P + 1)); done
  for k in $K; do for i in $(seq 40); do grep -q ready $o/$k.feed && break; sleep 0.25; done; TINYDROID_FRAME=$PWD/$o/$k.px $o/$k > $o/$k.log 2>&1 & echo $! > $o/$k.pid; done
  for i in $(seq 60); do grep -q done $o/before.feed && grep -q done $o/after.feed && break; sleep 0.25; done
  for t in 0.5 1.5 2; do sleep $t; for k in $K; do screencapture -x -o -l $($o/id $(cat $o/$k.pid) | head -1) $o/$k.png; sips -s format bmp $o/$k.png --out $o/$k.bmp > /dev/null; cp $o/$k.bmp $o/$n-$t-$k.bmp; done; done
  for k in $K; do tail -n 1 $o/$k.feed | sed "s/^/$n $k: /"; kill $(cat $o/$k.pid) $(cat $o/$k.fp) 2>/dev/null; done; sleep 0.5
done
python3 - <<'P'
import struct
def bmp(p):
    d = open(p, "rb").read(); at, = struct.unpack_from("<I", d, 10); w, h = struct.unpack_from("<ii", d, 18); b, = struct.unpack_from("<H", d, 28); line = (w * b // 8 + 3) & ~3
    return w, abs(h), lambda x, y: d[at + (h - 1 - y if h > 0 else y) * line + x * b // 8:][:3]
good = None
for n in range(1, 7):
    for t in ("0.5", "1.5", "2"):
        r = []
        for k in ("before", "after"):
            w, h, f = bmp(f"target/m/{n}-{t}-{k}.bmp"); v = [f(x, y) for y in range(60, h - 10, 9) for x in range(9, w - 9, 9)]
            if good is None: good = v
            bad = sum(max(abs(p - q) for p, q in zip(a, b)) > 24 for a, b in zip(v, good)); r.append(f"{k} {bad}/{len(v)} wrong, {len(set(v))} colours, e.g. {v[len(v)//3].hex()}")
        print(n, t, " | ".join(r))
P
exit 0
