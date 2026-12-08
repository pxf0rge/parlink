#!/usr/bin/env python3
from __future__ import annotations

from pathlib import Path

import paramiko

ROOT = Path(r"c:\Parlink\tools\parlink-laws-rewriter")
REMOTE = "/opt/parlink-laws-rewriter"
OUT = Path(r"c:\Parlink\tools\parlink-laws-rewriter\_deploy_out.txt")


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
        chunks.append(f"$ {cmd}\n[{code}] {text[:3000]}\n")
        if code != 0:
            raise RuntimeError(f"cmd failed ({code}): {cmd}\n{text}")
        return text

    sftp = client.open_sftp()
    sftp.put(str(ROOT / "rewrite_laws_bynara.py"), f"{REMOTE}/rewrite_laws_bynara.py")
    sftp.close()

    run("systemctl daemon-reload")
    run("systemctl enable --now parlink-laws-rewriter.service")
    run("systemctl restart parlink-laws-rewriter.service")
    run("sleep 8")
    run("systemctl is-active parlink-laws-rewriter.service")
    run("systemctl status parlink-laws-rewriter.service --no-pager -l | head -n 25")
    run(
        "tail -n 50 /opt/parlink-laws-rewriter/logs/rewriter.log 2>/dev/null; "
        "echo '---'; tail -n 30 /opt/parlink-laws-rewriter/logs/service.err 2>/dev/null; "
        "echo '---'; cat /opt/parlink-laws-rewriter/state.json 2>/dev/null"
    )
    client.close()
    OUT.write_text("\n".join(chunks), encoding="utf-8")
    print(f"Wrote {OUT}")


if __name__ == "__main__":
    main()
