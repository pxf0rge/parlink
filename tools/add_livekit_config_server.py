#!/usr/bin/env python3
"""Add livekit config block to production config.php on the server (idempotent)."""

from __future__ import annotations

import sys

sys.path.insert(0, r"c:\Parlink\tools")

from deploy_backend import connect, run

BLOCK = """
    'livekit' => [
        // SFU sessions (LiveKit). Media bypasses PHP; backend only issues tokens.
        'enabled' => false,
        'url' => '',
        'api_key' => '',
        'api_secret' => '',
        'webhook_secret' => '',
        'token_ttl_seconds' => 3600,
    ],
"""

REMOTE_CONFIG = "/var/www/parlinkapp/parlink_backend/config/config.php"

import base64

PHP_SCRIPT = """<?php
$f = '/var/www/parlinkapp/parlink_backend/config/config.php';
$content = file_get_contents($f);
if (strpos($content, "'livekit'") !== false) {
    echo "ALREADY_THERE\n";
    exit(0);
}
$pos = strrpos($content, '];');
if ($pos === false) {
    echo "ANCHOR_FAIL\n";
    exit(1);
}
$block = "    'livekit' => [\\n        'enabled' => false,\\n        'url' => '',\\n        'api_key' => '',\\n        'api_secret' => '',\\n        'webhook_secret' => '',\\n        'token_ttl_seconds' => 3600,\\n    ],\\n";
file_put_contents($f, substr($content, 0, $pos) . $block . substr($content, $pos));
echo "ADDED\n";
"""

def main() -> None:
    client = connect()
    try:
        b64 = base64.b64encode(PHP_SCRIPT.encode('utf-8')).decode('ascii')
        out = run(client, f"echo {b64} | base64 -d | php")
        print(out.strip())
        lint = run(client, f"php -l {REMOTE_CONFIG}")
        print(lint.strip())
    finally:
        client.close()


if __name__ == "__main__":
    main()
