#!/usr/bin/env python3
"""Deploy 6-worker rewriter and switch systemd units."""

from __future__ import annotations

from pathlib import Path

import paramiko

ROOT = Path(r"c:\Parlink\tools\parlink-laws-rewriter")
REMOTE = "/opt/parlink-laws-rewriter"
OUT = Path(r"c:\Parlink\tools\parlink-laws-rewriter\_workers_deploy.txt")


def main() -> None:
    secrets = Path(r"c:\Parlink\.deploy-secrets").read_text(encoding="utf-8")
    pwd = next(
        line.split("=", 1)[1].strip()
        for line in secrets.splitlines()
        if line.startswith("PARLINK_SSH_PASSWORD=")
    )
    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect("parlinkapp.ir", username="root", password=pwd, timeout=30)
    chunks: list[str] = []

    def run(cmd: str, timeout: int = 300) -> str:
        _, stdout, stderr = client.exec_command(cmd, timeout=timeout)
        out = stdout.read().decode("utf-8", "replace")
        err = stderr.read().decode("utf-8", "replace")
        code = stdout.channel.recv_exit_status()
        text = (out + err).strip()
        chunks.append(f"$ {cmd}\n[{code}] {text[:2500]}\n")
        return text

    sftp = client.open_sftp()
    sftp.put(str(ROOT / "rewrite_laws_bynara.py"), f"{REMOTE}/rewrite_laws_bynara.py")
    unit = (ROOT / "parlink-laws-rewriter@.service").read_text(encoding="utf-8")
    with sftp.file("/etc/systemd/system/parlink-laws-rewriter@.service", "w") as f:
        f.write(unit)
    sftp.close()

    # Stop old single service; start 6 workers
    run("systemctl stop parlink-laws-rewriter.service 2>/dev/null || true")
    run("systemctl disable parlink-laws-rewriter.service 2>/dev/null || true")
    run("systemctl daemon-reload")

    # Seed per-worker state from current progress so we don't redo id<=last
    # Worker N only takes ids where id%6==N, so last_id can be shared baseline.
    run(
        r"""
python3 - <<'PY'
import json
from pathlib import Path
base = Path('/opt/parlink-laws-rewriter')
legacy = base / 'state.json'
last = 0
processed = 0
if legacy.is_file():
    try:
        d = json.loads(legacy.read_text())
        last = int(d.get('last_id') or 0)
        processed = int(d.get('processed') or 0)
    except Exception:
        pass
# also peek state.w0 if exists
w0 = base / 'state.w0.json'
if w0.is_file():
    try:
        d = json.loads(w0.read_text())
        last = max(last, int(d.get('last_id') or 0))
    except Exception:
        pass
for i in range(6):
    p = base / f'state.w{i}.json'
    if p.is_file():
        continue
    p.write_text(json.dumps({
        'last_id': last,
        'processed': 0 if i else processed,
        'failed': 0,
        'garbage': 0,
        'worker': i,
        'workers': 6,
    }, indent=2))
    print('seeded', p, 'last_id', last)
print('baseline_last_id', last)
PY
"""
    )

    for i in range(6):
        run(f"systemctl enable --now parlink-laws-rewriter@{i}.service")

    run("sleep 6")
    run(
        "systemctl is-active parlink-laws-rewriter@{0..5}.service; "
        "echo '---'; tail -n 40 /opt/parlink-laws-rewriter/logs/rewriter.log"
    )
    client.close()
    OUT.write_text("\n".join(chunks), encoding="utf-8")
    print(f"Wrote {OUT}")


if __name__ == "__main__":
    main()
