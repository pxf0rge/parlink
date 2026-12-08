#!/usr/bin/env python3
from pathlib import Path
import time
import paramiko

secrets = Path(r"c:\Parlink\.deploy-secrets").read_text(encoding="utf-8")
pwd = next(l.split("=", 1)[1].strip() for l in secrets.splitlines() if l.startswith("PARLINK_SSH_PASSWORD="))
c = paramiko.SSHClient()
c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect("parlinkapp.ir", username="root", password=pwd, timeout=30)

def run(cmd, timeout=120):
    _, o, e = c.exec_command(cmd, timeout=timeout)
    code = o.channel.recv_exit_status()
    return code, (o.read() + e.read()).decode("utf-8", "replace")

time.sleep(45)
parts = []
for cmd in [
    "systemctl is-active parlink-laws-rewriter.service",
    "tail -n 80 /opt/parlink-laws-rewriter/logs/rewriter.log",
    "cat /opt/parlink-laws-rewriter/state.json || echo NO_STATE",
    "php -r \"$c=include '/var/www/parlinkapp/parlink_backend/config/config.local.php'; $d=$c['database']; $p=new PDO('mysql:host='.$d['host'].';dbname='.$d['name'].';charset=utf8mb4',$d['username'],$d['password']); $r=$p->query('SELECT id,title,LEFT(body_text,120) b, text_rewritten_at FROM laws WHERE id=1')->fetch(PDO::FETCH_ASSOC); echo json_encode($r, JSON_UNESCAPED_UNICODE);\"",
]:
    code, out = run(cmd)
    parts.append(f"### {cmd}\n[{code}]\n{out}\n")

Path(r"c:\Parlink\tools\parlink-laws-rewriter\_status.txt").write_text("\n".join(parts), encoding="utf-8")
print("ok")
c.close()
