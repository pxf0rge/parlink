#!/usr/bin/env python3
"""Deploy local parlink_backend to production SSH host."""

from __future__ import annotations

import argparse
import os
import shlex
import stat
import sys
from datetime import datetime
from pathlib import Path

import paramiko

HOST = "parlinkapp.ir"
USER = "root"
REMOTE_BACKEND = "/var/www/parlinkapp/parlink_backend"
REMOTE_ADMIN = "/var/www/parlinkapp/admin"
REMOTE_BACKUP_ROOT = "/var/backups/parlinkapp"
LOCAL_BACKEND = Path(r"c:\Parlink\xampp\htdocs\parlink_backend")
LOCAL_ADMIN = Path(r"c:\Parlink\xampp\htdocs\admin")

# Prefer env var; fall back to local secrets file (not for git).
SECRETS_FILE = Path(r"c:\Parlink\.deploy-secrets")

SKIP_DIR_NAMES = {
    ".git",
    "__pycache__",
    "node_modules",
    "majlis-browser",
    "vendor",
    ".idea",
    ".vscode",
}
SKIP_FILE_SUFFIXES = {".log", ".tmp", ".bak"}
SKIP_REMOTE_ONLY = {
    # Never overwrite production config/secrets/uploads from local.
    "config/config.local.php",
    "config/config.php",  # keep server production config
}


def load_password() -> str:
    env = os.environ.get("PARLINK_SSH_PASSWORD")
    if env:
        return env
    if SECRETS_FILE.exists():
        for line in SECRETS_FILE.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line.startswith("PARLINK_SSH_PASSWORD="):
                return line.split("=", 1)[1].strip().strip('"').strip("'")
    raise SystemExit(
        "Missing SSH password. Set PARLINK_SSH_PASSWORD or create c:\\Parlink\\.deploy-secrets"
    )


def connect() -> paramiko.SSHClient:
    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(
        HOST,
        username=USER,
        password=load_password(),
        timeout=60,
        banner_timeout=120,
        auth_timeout=60,
        allow_agent=False,
        look_for_keys=False,
    )
    return client


def run(client: paramiko.SSHClient, cmd: str) -> str:
    stdin, stdout, stderr = client.exec_command(cmd)
    out = stdout.read().decode("utf-8", errors="replace")
    err = stderr.read().decode("utf-8", errors="replace")
    code = stdout.channel.recv_exit_status()
    if code != 0:
        raise RuntimeError(f"cmd failed ({code}): {cmd}\n{err or out}")
    return out


def should_skip(rel: Path) -> bool:
    parts = set(rel.parts)
    if parts & SKIP_DIR_NAMES:
        return True
    if any(rel.name.endswith(suf) for suf in SKIP_FILE_SUFFIXES):
        return True
    posix = rel.as_posix()
    if posix in SKIP_REMOTE_ONLY:
        return True
    if posix.startswith("uploads/"):
        return True
    if posix.startswith("tools/majlis-browser/"):
        return True
    return False


def ensure_remote_dir(sftp: paramiko.SFTPClient, path: str) -> None:
    parts = path.strip("/").split("/")
    cur = ""
    for p in parts:
        cur += "/" + p
        try:
            sftp.stat(cur)
        except FileNotFoundError:
            sftp.mkdir(cur)


def upload_file(sftp: paramiko.SFTPClient, local: Path, remote: str) -> None:
    ensure_remote_dir(sftp, str(Path(remote).parent).replace("\\", "/"))
    sftp.put(str(local), remote)


def backup_remote_files(
    client: paramiko.SSHClient,
    remote_root: str,
    rel_paths: list[str],
    label: str,
) -> str | None:
    """Copy existing remote target files into a timestamped backup folder outside web root."""
    if not rel_paths:
        return None
    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    backup_dir = f"{REMOTE_BACKUP_ROOT}/{ts}_{label}"
    quoted_root = shlex.quote(remote_root)
    quoted_backup = shlex.quote(backup_dir)
    # Feed relative paths via stdin to avoid command-length limits.
    stdin, stdout, stderr = client.exec_command(
        f"umask 077 && cd {quoted_root} && count=0; "
        f"while IFS= read -r rel; do "
        f"  if [ -f \"$rel\" ]; then "
        f"    mkdir -p {quoted_backup}/\"$(dirname \"$rel\")\" && "
        f"    cp -p \"$rel\" {quoted_backup}/\"$rel\" && count=$((count+1)); "
        f"  fi; "
        f"done; echo \"BACKED_UP:$count\""
    )
    stdin.write("\n".join(rel_paths) + "\n")
    stdin.channel.shutdown_write()
    out = stdout.read().decode("utf-8", errors="replace")
    err = stderr.read().decode("utf-8", errors="replace")
    code = stdout.channel.recv_exit_status()
    if code != 0:
        raise RuntimeError(f"backup failed ({code}): {err or out}")
    for line in out.splitlines():
        if line.startswith("BACKED_UP:"):
            count = int(line.split(":", 1)[1].strip() or "0")
            if count > 0:
                print(f"Backed up {count} existing file(s) to {backup_dir}", flush=True)
                return backup_dir
    return None


def deploy(paths: list[str] | None = None, backup: bool = True) -> None:
    if not LOCAL_BACKEND.exists():
        raise SystemExit(f"Local backend missing: {LOCAL_BACKEND}")

    client = connect()
    try:
        print(f"Connected to {HOST}")
        print(f"Remote: {REMOTE_BACKEND}")

        files: list[Path] = []
        if paths:
            for p in paths:
                lp = Path(p)
                if not lp.is_absolute():
                    lp = LOCAL_BACKEND / p
                if not lp.exists():
                    raise SystemExit(f"File not found: {lp}")
                files.append(lp)
        else:
            for root, dirs, filenames in os.walk(LOCAL_BACKEND):
                root_path = Path(root)
                rel_root = root_path.relative_to(LOCAL_BACKEND)
                dirs[:] = [d for d in dirs if d not in SKIP_DIR_NAMES]
                if should_skip(rel_root) and str(rel_root) != ".":
                    dirs[:] = []
                    continue
                for name in filenames:
                    lp = root_path / name
                    rel = lp.relative_to(LOCAL_BACKEND)
                    if should_skip(rel):
                        continue
                    files.append(lp)

        rel_paths = [lp.relative_to(LOCAL_BACKEND).as_posix() for lp in files]
        if backup:
            backup_remote_files(client, REMOTE_BACKEND, rel_paths, "backend")

        sftp = client.open_sftp()
        uploaded = 0
        for lp, rel in zip(files, rel_paths):
            remote = f"{REMOTE_BACKEND}/{rel}"
            upload_file(sftp, lp, remote)
            uploaded += 1
            if uploaded % 25 == 0:
                print(f"  ... {uploaded} files", flush=True)

        sftp.close()
        run(client, f"chown -R www-data:www-data {REMOTE_BACKEND}")
        # Keep writable uploads if present
        run(
            client,
            f"mkdir -p {REMOTE_BACKEND}/uploads && chown -R www-data:www-data {REMOTE_BACKEND}/uploads && chmod -R ug+rwX {REMOTE_BACKEND}/uploads || true",
        )
        health = run(
            client,
            "curl -s -o /dev/null -w '%{http_code}' https://parlinkapp.ir/parlink_backend/api/health",
        ).strip()
        print(f"Uploaded {uploaded} file(s). Health HTTP {health}", flush=True)
    finally:
        client.close()


def deploy_admin(paths: list[str] | None = None, backup: bool = True) -> None:
    if not LOCAL_ADMIN.exists():
        raise SystemExit(f"Local admin missing: {LOCAL_ADMIN}")

    client = connect()
    try:
        print(f"Connected to {HOST}")
        print(f"Remote admin: {REMOTE_ADMIN}")

        files: list[Path] = []
        if paths:
            for p in paths:
                lp = Path(p)
                if not lp.is_absolute():
                    lp = LOCAL_ADMIN / p
                if not lp.exists():
                    raise SystemExit(f"File not found: {lp}")
                files.append(lp)
        else:
            for root, dirs, filenames in os.walk(LOCAL_ADMIN):
                root_path = Path(root)
                rel_root = root_path.relative_to(LOCAL_ADMIN)
                dirs[:] = [d for d in dirs if d not in SKIP_DIR_NAMES]
                if should_skip(rel_root) and str(rel_root) != ".":
                    dirs[:] = []
                    continue
                for name in filenames:
                    lp = root_path / name
                    rel = lp.relative_to(LOCAL_ADMIN)
                    if should_skip(rel):
                        continue
                    files.append(lp)

        rel_paths = [lp.relative_to(LOCAL_ADMIN).as_posix() for lp in files]
        if backup:
            backup_remote_files(client, REMOTE_ADMIN, rel_paths, "admin")

        sftp = client.open_sftp()
        uploaded = 0
        for lp, rel in zip(files, rel_paths):
            remote = f"{REMOTE_ADMIN}/{rel}"
            upload_file(sftp, lp, remote)
            uploaded += 1
            if uploaded % 25 == 0:
                print(f"  ... {uploaded} files")

        sftp.close()
        run(client, f"chown -R www-data:www-data {REMOTE_ADMIN}")
        print(f"Uploaded {uploaded} admin file(s).")
    finally:
        client.close()


def probe() -> None:
    client = connect()
    try:
        out = run(
            client,
            "grep -n 'password/login\\|password/verify' /var/www/parlinkapp/parlink_backend/index.php | head; "
            "ls /var/www/parlinkapp/parlink_backend/database/rep_accounts_schema.sql 2>/dev/null || echo NO_REP_SCHEMA; "
            "ls /var/www/parlinkapp/parlink_backend/tools/migrate_rep_accounts.php 2>/dev/null || echo NO_MIGRATE; "
            "curl -s -o /dev/null -w 'health:%{http_code}\\n' https://parlinkapp.ir/parlink_backend/api/health",
        )
        print(out)
    finally:
        client.close()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("paths", nargs="*", help="Relative paths under parlink_backend")
    parser.add_argument("--all", action="store_true", help="Sync all backend files")
    parser.add_argument("--admin", action="store_true", help="Sync admin panel files")
    parser.add_argument("--probe", action="store_true", help="Probe remote backend status")
    parser.add_argument(
        "--no-backup",
        action="store_true",
        help="Skip pre-overwrite remote backup in /var/backups/parlinkapp",
    )
    args = parser.parse_args()
    do_backup = not args.no_backup
    if args.probe:
        probe()
        return
    if args.admin:
        deploy_admin(None if args.all or not args.paths else args.paths, backup=do_backup)
        return
    if args.all:
        deploy(None, backup=do_backup)
    elif args.paths:
        deploy(args.paths, backup=do_backup)
    else:
        parser.print_help()
        sys.exit(1)


if __name__ == "__main__":
    main()
