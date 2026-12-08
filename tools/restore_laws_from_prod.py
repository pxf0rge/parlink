#!/usr/bin/env python3
# -*- coding: utf-8 -*-
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import paramiko

SECRETS = Path(r"c:\Parlink\.deploy-secrets")
DUMP = Path(r"c:\Parlink\tools\_laws_restore.sql.gz")
MYSQL = Path(r"c:\Parlink\xampp\mysql\bin\mysql.exe")
PHP = Path(r"c:\Parlink\xampp\php\php.exe")


def pw() -> str:
    for line in SECRETS.read_text(encoding="utf-8").splitlines():
        if line.strip().startswith("PARLINK_SSH_PASSWORD="):
            return line.split("=", 1)[1].strip().strip('"').strip("'")
    raise SystemExit("no password")


def main() -> None:
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    print("connecting...", flush=True)
    c.connect(
        "parlinkapp.ir",
        username="root",
        password=pw(),
        timeout=30,
        banner_timeout=60,
        auth_timeout=30,
        allow_agent=False,
        look_for_keys=False,
    )
    print("connected", flush=True)

    # Write credentials to a temp defaults file on server (avoid shell metachar issues)
    setup = r"""
php -r '
$a=require "/var/www/parlinkapp/parlink_backend/bootstrap.php";
$d=$a["config"]["database"];
$cnf = "[client]\nhost=".$d["host"]."\nport=".$d["port"]."\nuser=".$d["username"]."\npassword=\"" . addcslashes($d["password"], "\\\"") . "\"\n";
file_put_contents("/tmp/.parlink.cnf", $cnf);
chmod("/tmp/.parlink.cnf", 0600);
echo $d["name"];
'
"""
    stdin, stdout, stderr = c.exec_command(setup)
    dbname = stdout.read().decode().strip()
    err = stderr.read().decode()
    if not dbname:
        raise SystemExit(f"config fail: {err}")
    print(f"dbname={dbname}", flush=True)

    count_cmd = f'mysql --defaults-extra-file=/tmp/.parlink.cnf -N {dbname} -e "SELECT COUNT(*) FROM laws"'
    stdin, stdout, stderr = c.exec_command(count_cmd)
    count = stdout.read().decode().strip()
    print(f"prod laws={count}", flush=True)
    if count in ("", "0"):
        c.exec_command("rm -f /tmp/.parlink.cnf")
        raise SystemExit("prod laws empty")

    dump_cmd = (
        f"mysqldump --defaults-extra-file=/tmp/.parlink.cnf --single-transaction "
        f"--quick --no-tablespaces --hex-blob {dbname} laws "
        f"| gzip -c > /tmp/parlink_laws.sql.gz; "
        f"echo EXIT:$?; ls -lh /tmp/parlink_laws.sql.gz; "
        f"rm -f /tmp/.parlink.cnf"
    )
    print("dumping (gzip)...", flush=True)
    stdin, stdout, stderr = c.exec_command(dump_cmd, timeout=900)
    print(stdout.read().decode("utf-8", "replace"), flush=True)
    e = stderr.read().decode("utf-8", "replace")
    if e.strip():
        print("stderr:", e[:500], flush=True)

    print("downloading...", flush=True)
    sftp = c.open_sftp()
    sftp.get("/tmp/parlink_laws.sql.gz", str(DUMP))
    sftp.close()
    c.exec_command("rm -f /tmp/parlink_laws.sql.gz")
    c.close()
    print(f"local gz size={DUMP.stat().st_size}", flush=True)

    print("importing...", flush=True)
    # gunzip via python
    import gzip

    sql = gzip.decompress(DUMP.read_bytes())
    proc = subprocess.run(
        [str(MYSQL), "-u", "root", "--default-character-set=utf8mb4", "parlink"],
        input=sql,
        capture_output=True,
    )
    if proc.returncode != 0:
        sys.stderr.write(proc.stderr.decode("utf-8", "replace")[:2000] + "\n")
        raise SystemExit(proc.returncode)

    v = subprocess.run(
        [
            str(PHP),
            "-r",
            "$app=require 'c:/Parlink/xampp/htdocs/parlink_backend/bootstrap.php';"
            "$pdo=\\Parlink\\Core\\Database::connection($app['config']);"
            "echo 'local_laws='.$pdo->query('SELECT COUNT(*) FROM laws')->fetchColumn().PHP_EOL;",
        ],
        capture_output=True,
        text=True,
    )
    print(v.stdout, flush=True)
    DUMP.unlink(missing_ok=True)
    print("DONE", flush=True)


if __name__ == "__main__":
    main()
