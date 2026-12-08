#!/usr/bin/env python3
"""Configure LiveKit SFU and production config.php on the server."""

from __future__ import annotations

import base64
import os
import re
import secrets
import sys

sys.path.insert(0, r"c:\Parlink\tools")
from deploy_backend import connect, run

REMOTE_CONFIG = "/var/www/parlinkapp/parlink_backend/config/config.php"
REMOTE_LK_YAML = "/etc/livekit.yaml"


def main() -> None:
    client = connect()
    try:
        print("[1/5] Reading LiveKit server configuration on remote host...")
        raw_yaml = run(client, f"cat {REMOTE_LK_YAML}")
        
        # Extract api_key and api_secret from keys: block
        # Format in livekit.yaml:
        # keys:
        #   api_key: api_secret
        match = re.search(r"keys:\s*\n\s*([a-zA-Z0-9_\-]+):\s*([a-zA-Z0-9_\-]+)", raw_yaml)
        if match:
            api_key = match.group(1).strip()
            api_secret = match.group(2).strip()
            print(f"  Found existing API key: {api_key[:6]}***")
        else:
            api_key = f"lk_parlink_{secrets.token_hex(6)}"
            api_secret = secrets.token_urlsafe(32)
            print(f"  Generated new API key: {api_key[:6]}***")

        webhook_secret = secrets.token_urlsafe(32)
        print("  Generated secure webhook_secret: ***")

        # [2/5] Update /etc/livekit.yaml with proper RTC ports and single-port UDP
        updated_yaml = f"""port: 7880
bind_addresses:
  - "127.0.0.1"
  - "89.44.241.142"

rtc:
  udp_port: 7882
  tcp_port: 7881
  port_range_start: 50000
  port_range_end: 60000
  use_external_ip: true

keys:
  {api_key}: {api_secret}

webhook:
  api_key: {api_key}
  urls:
    - "https://parlinkapp.ir/parlink_backend/api/livekit/webhook"
"""
        b64_yaml = base64.b64encode(updated_yaml.encode("utf-8")).decode("ascii")
        run(client, f"echo {b64_yaml} | base64 -d > {REMOTE_LK_YAML}")
        run(client, f"chmod 600 {REMOTE_LK_YAML}")
        
        print("[2/5] Restarting livekit systemd service...")
        run(client, "systemctl daemon-reload && systemctl restart livekit")
        status = run(client, "systemctl is-active livekit").strip()
        print(f"  livekit status: {status}")
        if status != "active":
            raise RuntimeError(f"LiveKit failed to start: {run(client, 'journalctl -u livekit -n 20 --no-pager')}")

        # [3/5] Patch production config.php with LiveKit settings
        print("[3/5] Patching /var/www/parlinkapp/parlink_backend/config/config.php...")
        php_patch = f"""<?php
$f = '{REMOTE_CONFIG}';
$content = file_get_contents($f);

$replacement = "    'livekit' => [\\n" .
    "        'enabled' => true,\\n" .
    "        'url' => 'wss://parlinkapp.ir',\\n" .
    "        'api_key' => '{api_key}',\\n" .
    "        'api_secret' => '{api_secret}',\\n" .
    "        'webhook_secret' => '{webhook_secret}',\\n" .
    "        'token_ttl_seconds' => 3600,\\n" .
    "    ],";

if (strpos($content, "'livekit'") !== false) {{
    $content = preg_replace("/\\s*'livekit'\\s*=>\\s*\\[[^\\]]*\\],/s", "\\n" . $replacement, $content, 1);
}} else {{
    $pos = strrpos($content, '];');
    if ($pos !== false) {{
        $content = substr($content, 0, $pos) . $replacement . "\\n" . substr($content, $pos);
    }}
}}

file_put_contents($f, $content);
echo "CONFIG_PATCHED\\n";
"""
        b64_php = base64.b64encode(php_patch.encode("utf-8")).decode("ascii")
        out = run(client, f"echo {b64_php} | base64 -d | php")
        print(f"  {out.strip()}")

        # [4/5] Lint config.php
        lint = run(client, f"php -l {REMOTE_CONFIG}")
        print(f"  {lint.strip()}")
        if "No syntax errors" not in lint:
            raise RuntimeError(f"PHP syntax error in config.php: {lint}")

        # [5/5] Verify ports
        print("[5/5] Checking listening ports...")
        ports = run(client, "livekit-server ports --config /etc/livekit.yaml")
        print(ports.strip())
        
        print("\nSUCCESS: LiveKit production SFU successfully provisioned and configured!")

    finally:
        client.close()


if __name__ == "__main__":
    main()
