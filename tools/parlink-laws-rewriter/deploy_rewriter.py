#!/usr/bin/env python3
"""Deploy laws rewriter to parlinkapp.ir and enable systemd unit."""

from __future__ import annotations

import os
from pathlib import Path

import paramiko

ROOT = Path(r"c:\Parlink\tools\parlink-laws-rewriter")
REMOTE = "/opt/parlink-laws-rewriter"


def load_bynara_key() -> str:
    env = os.environ.get("BYNARA_API_KEY", "").strip()
    if env:
        return env
    secrets_file = Path(r"c:\Parlink\.deploy-secrets")
    if secrets_file.exists():
        for line in secrets_file.read_text(encoding="utf-8").splitlines():
            if line.strip().startswith("BYNARA_API_KEY="):
                return line.split("=", 1)[1].strip().strip('"').strip("'")
    raise SystemExit("Missing BYNARA_API_KEY env var or entry in c:\\Parlink\\.deploy-secrets")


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

    def run(cmd: str, timeout: int = 300) -> str:
        _, stdout, stderr = client.exec_command(cmd, timeout=timeout)
        out = stdout.read().decode("utf-8", "replace")
        err = stderr.read().decode("utf-8", "replace")
        code = stdout.channel.recv_exit_status()
        text = (out + err).strip()
        print(f"$ {cmd}\n[{code}] {text[:2000]}\n")
        if code != 0 and "warning" not in text.lower():
            raise RuntimeError(f"cmd failed ({code}): {cmd}\n{text}")
        return text

    run(f"mkdir -p {REMOTE}/logs")
    sftp = client.open_sftp()
    for name in ("rewrite_laws_bynara.py", "requirements.txt"):
        local = ROOT / name
        remote = f"{REMOTE}/{name}"
        sftp.put(str(local), remote)
        print("uploaded", name)

    api_key = load_bynara_key()
    secrets_body = (
        f"BYNARA_API_KEY={api_key}\n"
        "BYNARA_MODEL=agnes-3-flash\n"
        "BYNARA_API_URL=https://router.bynara.id/v1/chat/completions\n"
    )
    with sftp.file(f"{REMOTE}/secrets.env", "w") as f:
        f.write(secrets_body)
    sftp.close()
    run(f"chmod 600 {REMOTE}/secrets.env")
    run(f"chmod 755 {REMOTE}/rewrite_laws_bynara.py")

    run("pip3 install --break-system-packages -q pymysql")
    # unit file
    unit = (ROOT / "parlink-laws-rewriter.service").read_text(encoding="utf-8")
    run(f"cat > /etc/systemd/system/parlink-laws-rewriter.service <<'EOF'\n{unit}\nEOF")
    run("systemctl daemon-reload")
    run("systemctl enable parlink-laws-rewriter.service")
    run("systemctl restart parlink-laws-rewriter.service")
    run("sleep 3; systemctl is-active parlink-laws-rewriter.service; tail -n 40 /opt/parlink-laws-rewriter/logs/rewriter.log 2>/dev/null || tail -n 40 /opt/parlink-laws-rewriter/logs/service.out")
    client.close()
    print("DONE")


if __name__ == "__main__":
    main()
