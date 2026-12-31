# Stands in for the device: pictures in shared memory, and sound if asked. feed.py <port> <file> <still|moving|loud>
import sys, os, socket, base64, hashlib, struct, mmap, time, threading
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
while True:
    t += 1 / RATE; time.sleep(max(0, t - time.time())); n += 1
    if how != "still": p = pics[n % len(pics)]; m[:len(p)] = p; msg(pic)
    if how == "loud": msg(b"\0" * 4 + struct.pack("<h", 40) * 1600)
    if n % 600 == 0: print("sent", n, "answers", got[0], flush=True)
