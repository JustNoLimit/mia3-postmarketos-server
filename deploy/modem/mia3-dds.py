#!/usr/bin/python3 -I
# Qualcomm DSDS: modem boots with default data subscription = secondary (no SIM) -> every data call fails "no-service".
# Switch DDS to primary via raw QMI DSD (service 42) SWITCH_DDS (0x4E). Android's qcril does the same.
import socket, struct, subprocess, time
def port():
    for l in subprocess.check_output(['qrtr-lookup'], text=True).splitlines()[1:]:
        f = l.split()
        if f and f[0] == '42': return int(f[4])
for _ in range(90):
    p = port()
    if p: break
    time.sleep(2)
else: raise SystemExit('DSD service not found')
s = socket.socket(42, socket.SOCK_DGRAM); s.settimeout(10)
def req(mid, tlv=b''):
    s.sendto(struct.pack('<BHHH', 0, 1, mid, len(tlv)) + tlv, (0, p)); return s.recv(4096)[7:]
req(0x4E, struct.pack('<BHI', 1, 4, 1))
time.sleep(2)
print('DDS now', req(0x4F).hex())
