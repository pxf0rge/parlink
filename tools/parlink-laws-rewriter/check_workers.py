#!/usr/bin/env python3
from pathlib import Path
import time
import paramiko

secrets = Path(r"c:\Parlink\.deploy-secrets").read_text(encoding="utf-8")
pwd = next(l.split("=", 1)[1].strip() for l in secrets.splitlines() if l.startswith("PARLINK_SSH_PASSWORD="))
c = paramiko.SSHClient()
c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect("parlinkapp.ir", username="root", password=pwd, timeout=30)

def run(cmd, timeout=60):
    _, o, e = c.exec_command(cmd, timeout=timeout)
    o.channel.recv_exit_status()
    return (o.read() + e.read()).decode("utf-8", "replace")

time.sleep(25)
out = []
out.append(run("systemctl is-active parlink-laws-rewriter@{0,1,2,3,4,5}.service"))
out.append(run("ps aux | grep rewrite_laws_bynara | grep -v grep"))
out.append(run("tail -n 60 /opt/parlink-laws-rewriter/logs/rewriter.log | sed 's/\\x1b\\[[0-9;]*m//g'"))
out.append(run("ls -la /opt/parlink-laws-rewriter/state.w*.json; echo '---'; for i in 0 1 2 3 4 5; do echo -n \"w$i \"; python3 -c \"import json;d=json.load(open('/opt/parlink-laws-rewriter/state.w$i.json'));print('last',d.get('last_id'),'done',d.get('processed'))\"; done"))
Path(r"c:\Parlink\tools\parlink-laws-rewriter\_workers_status.txt").write_text("\n".join(out), encoding="utf-8")
print("ok")
c.close()
