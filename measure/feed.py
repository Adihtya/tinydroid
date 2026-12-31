# Stands in for the device: pictures in shared memory, and sound if asked. feed.py <port> <file> <still|moving|loud>
import random, sys, os, socket, base64, hashlib, struct, mmap, time, threading
port, path, how = int(sys.argv[1]), sys.argv[2], sys.argv[3]
W, H, RATE = int(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6])
fd = os.open(path, os.O_RDWR | os.O_CREAT, 0o600); os.ftruncate(fd, 16 << 20); m = mmap.mmap(fd, 16 << 20)
rows = [(bytes([i & 255, (i * 3) & 255, (i * 7) & 255, 255]) * W) for i in range(H + 256)]
pics = [b"".join(rows[k:k + H]) for k in range(0, 256, 64)]
m[:len(pics[0])] = pics[0]
l = socket.socket(); l.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); l.bind(("127.0.0.1", port)); l.listen(4)
print("ready", flush=True)
c, _ = l.accept(); q = b""
while b"\r\n\r\n" not in q: q += c.recv(4096)
key = [x.split(b":", 1)[1].strip() for x in q.split(b"\r\n") if x.lower().startswith(b"sec-websocket-key")][0]
c.sendall(b"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: " + base64.b64encode(hashlib.sha1(key + b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest()) + b"\r\n\r\n")
got = [0]
def hear():
    while True:
        d = c.recv(65536)
        if not d: os._exit(0)
        got[0] += len(d)
threading.Thread(target=hear, daemon=True).start()
def msg(d): c.sendall((bytes([0x82, len(d)]) if len(d) < 126 else b"\x82\x7e" + struct.pack(">H", len(d))) + d)
pic = struct.pack("<6H", W, H, 0, 0, W, H); n = 0; t = time.time()
msg(pic)
random.seed(7); end = time.time() + float(sys.argv[7])
# (upper left red, upper right green, below blue: whoever turns it over or mixes up colours is seen)
base = b"".join((b"\xff\0\0\xff" * (W // 2) + b"\0\xff\0\xff" * (W - W // 2)) if y < H // 2 else b"\0\0\xff\xff" * W for y in range(H))
while n < RATE * float(sys.argv[7]):
    t += 1 / RATE; time.sleep(max(0, t - time.time())); n += 1
    # not faster than the window takes them, as the device does
    while got[0] < 8 * (n - 1): time.sleep(0.001)
    if n % 3: p = pics[n % len(pics)]; m[:len(p)] = p; msg(pic)
    else:
        w, h = random.randint(1, W), random.randint(1, H); x, y = random.randint(0, W - w), random.randint(0, H - h); c0 = bytes([n & 255, 90, 200, 255]) * w
        for k in range(y, y + h): m[(k * W + x) * 4:(k * W + x + w) * 4] = c0
        msg(struct.pack("<6H", W, H, x, y, w, h))
    msg(b"\0" * 4 + struct.pack("<h", 40) * 1600)
m[:len(base)] = base; msg(pic)
for n2 in range(40):
    w, h = random.randint(1, W // 3), random.randint(1, H // 6); x, y = random.randint(0, W - w), random.randint(0, H - h); c0 = bytes([n2 * 6, 255 - n2 * 5, 128, 255]) * w
    for k in range(y, y + h): m[(k * W + x) * 4:(k * W + x + w) * 4] = c0
    msg(struct.pack("<6H", W, H, x, y, w, h)); time.sleep(0.03)
print("done", n, "answers", got[0], flush=True)
time.sleep(60)
