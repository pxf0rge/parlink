#!/usr/bin/env python3
"""One-off: deploy period/phone files with retries + long banner timeout."""
from __future__ import annotations

import os
import time
from pathlib import Path

import paramiko

HOST = "parlinkapp.ir"
USER = "root"
REMOTE_BACKEND = "/var/www/parlinkapp/parlink_backend"
REMOTE_ADMIN = "/var/www/parlinkapp/admin"
LOCAL_BACKEND = Path(r"c:\Parlink\xampp\htdocs\parlink_backend")
LOCAL_ADMIN = Path(r"c:\Parlink\xampp\htdocs\admin")
SECRETS = Path(r"c:\Parlink\.deploy-secrets")

FILES = [
    "models/User.php",
    "services/AdminCoreService.php",
    "services/AuthService.php",
    "api/auth/AuthController.php",
    "index.php",
    "tools/migrate_rep_period_and_change_phone.php",
]


def password() -> str:
    env = os.environ.get("PARLINK_SSH_PASSWORD")
    if env:
        return env
    for line in SECRETS.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line.startswith("PARLINK_SSH_PASSWORD="):
            return line.split("=", 1)[1].strip().strip('"').strip("'")
    raise SystemExit("no password")


def connect() -> paramiko.SSHClient:
    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(
        HOST,
        username=USER,
        password=password(),
        timeout=60,
        banner_timeout=120,
        auth_timeout=60,
        allow_agent=False,
        look_for_keys=False,
    )
    return client


def ensure_dir(sftp: paramiko.SFTPClient, path: str) -> None:
    parts = path.strip("/").split("/")
    cur = ""
    for p in parts:
        cur += "/" + p
        try:
            sftp.stat(cur)
        except FileNotFoundError:
            sftp.mkdir(cur)


def main() -> None:
    last: Exception | None = None
    client: paramiko.SSHClient | None = None
    for attempt in range(1, 8):
        try:
            print(f"connect attempt {attempt}...")
            client = connect()
            print("connected")
            break
        except Exception as e:
            last = e
            print(f"fail {attempt}: {type(e).__name__}: {e}")
            time.sleep(10 * attempt)
    if client is None:
        raise SystemExit(f"could not connect: {last}")

    try:
        sftp = client.open_sftp()
        for rel in FILES:
            local = LOCAL_BACKEND / rel
            remote = f"{REMOTE_BACKEND}/{rel}"
            ensure_dir(sftp, Path(remote).parent.as_posix())
            print(f"upload {rel}")
            sftp.put(str(local), remote)

        admin_js = LOCAL_ADMIN / "js" / "modules" / "core.js"
        remote_admin = f"{REMOTE_ADMIN}/js/modules/core.js"
        ensure_dir(sftp, Path(remote_admin).parent.as_posix())
        print("upload admin js/modules/core.js")
        sftp.put(str(admin_js), remote_admin)
        sftp.close()

        print("run migrate...")
        _, stdout, stderr = client.exec_command(
            f"php {REMOTE_BACKEND}/tools/migrate_rep_period_and_change_phone.php"
        )
        out = stdout.read().decode("utf-8", errors="replace")
        err = stderr.read().decode("utf-8", errors="replace")
        code = stdout.channel.recv_exit_status()
        print(out or err)
        if code != 0:
            raise SystemExit(f"migrate failed ({code}): {err or out}")

        print("health check...")
        _, stdout, stderr = client.exec_command(
            "curl -sS -o /tmp/pl_health.json -w '%{http_code}' "
            "https://parlinkapp.ir/parlink_backend/api/health"
        )
        code_body = stdout.read().decode()
        print("health http:", code_body)
        print("done")
    finally:
        client.close()


if __name__ == "__main__":
    main()
