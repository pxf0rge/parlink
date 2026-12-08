#!/usr/bin/env python3
"""Fetch law rewrite progress + logs from production."""
from pathlib import Path
import paramiko

OUT = Path(r"c:\Parlink\tools\parlink-laws-rewriter\_rewrite_status_now.txt")
secrets = Path(r"c:\Parlink\.deploy-secrets").read_text(encoding="utf-8")
pwd = next(
    line.split("=", 1)[1].strip()
    for line in secrets.splitlines()
    if line.startswith("PARLINK_SSH_PASSWORD=")
)

client = paramiko.SSHClient()
client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
client.connect("parlinkapp.ir", username="root", password=pwd, timeout=30)


def run(cmd: str, timeout: int = 90) -> str:
    _, stdout, stderr = client.exec_command(cmd, timeout=timeout)
    stdout.channel.recv_exit_status()
    return (stdout.read() + stderr.read()).decode("utf-8", "replace")


parts: list[str] = []

parts.append("=== DB COUNTS ===")
parts.append(
    run(
        r"""php -r '
$c=include "/var/www/parlinkapp/parlink_backend/config/config.local.php";
$d=$c["database"];
$p=new PDO("mysql:host=".$d["host"].";dbname=".$d["name"].";charset=utf8mb4",$d["username"],$d["password"]);
$total=(int)$p->query("SELECT COUNT(*) FROM laws")->fetchColumn();
$rewritten=(int)$p->query("SELECT COUNT(*) FROM laws WHERE text_rewritten_at IS NOT NULL")->fetchColumn();
$pending=(int)$p->query("SELECT COUNT(*) FROM laws WHERE text_rewritten_at IS NULL AND body_text_raw IS NOT NULL AND TRIM(body_text_raw)<>\"\"")->fetchColumn();
$empty=(int)$p->query("SELECT COUNT(*) FROM laws WHERE text_rewritten_at IS NULL AND (body_text_raw IS NULL OR TRIM(body_text_raw)=\"\")")->fetchColumn();
$latest=$p->query("SELECT id, LEFT(title,80) AS title, text_rewritten_at FROM laws WHERE text_rewritten_at IS NOT NULL ORDER BY text_rewritten_at DESC LIMIT 10")->fetchAll(PDO::FETCH_ASSOC);
echo json_encode([
  "total"=>$total,
  "rewritten"=>$rewritten,
  "pending_with_raw"=>$pending,
  "no_raw_text"=>$empty,
  "pct"=> $total ? round(100.0*$rewritten/$total, 2) : 0,
  "latest"=>$latest,
], JSON_UNESCAPED_UNICODE|JSON_PRETTY_PRINT);
'"""
    )
)

parts.append("=== WORKERS ACTIVE ===")
parts.append(run("systemctl is-active parlink-laws-rewriter@{0,1,2,3,4,5}.service; echo ---; systemctl is-active parlink-laws-rewriter.service || true"))

parts.append("=== PROCESSES ===")
parts.append(run("ps aux | grep rewrite_laws | grep -v grep || true"))

parts.append("=== FILES ===")
parts.append(run("ls -la /opt/parlink-laws-rewriter/logs/ 2>&1; echo ---; ls -la /opt/parlink-laws-rewriter/state*.json 2>&1"))

parts.append("=== STATE SUMMARY ===")
parts.append(
    run(
        """python3 - <<'PY'
import json, glob, os
base='/opt/parlink-laws-rewriter'
files=sorted(glob.glob(base+'/state*.json'))
total_done=0
for f in files:
    try:
        d=json.load(open(f))
    except Exception as e:
        print(os.path.basename(f), 'ERR', e)
        continue
    done=d.get('processed') or d.get('done') or 0
    try:
        total_done += int(done)
    except Exception:
        pass
    print(os.path.basename(f),
          'last_id=', d.get('last_id'),
          'processed=', done,
          'ok=', d.get('ok'),
          'fail=', d.get('fail'),
          'errors=', d.get('errors'))
print('SUM_PROCESSED_STATE', total_done)
PY"""
    )
)

parts.append("=== REWRITER LOG (last 100) ===")
parts.append(
    run(
        "tail -n 100 /opt/parlink-laws-rewriter/logs/rewriter.log 2>/dev/null "
        "| sed 's/\\x1b\\[[0-9;]*m//g' "
        "|| echo NO_MAIN_LOG"
    )
)

parts.append("=== PER-WORKER / ERR LOGS ===")
parts.append(
    run(
        "for f in /opt/parlink-laws-rewriter/logs/*; do "
        "[ -f \"$f\" ] || continue; "
        "echo ===== \"$f\" =====; "
        "tail -n 30 \"$f\" | sed 's/\\x1b\\[[0-9;]*m//g'; "
        "echo; "
        "done"
    )
)

text = "\n".join(parts)
OUT.write_text(text, encoding="utf-8")
print(text)
client.close()
print(f"\nSaved to {OUT}")
