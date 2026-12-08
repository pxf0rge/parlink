import re
import sys
from pathlib import Path

sys.path.insert(0, r"c:\Parlink\tools")
from deploy_backend import connect, run

def main():
    client = connect()
    try:
        # Check ports listening
        ports = run(client, "ss -tulpn | grep -E 'livekit|7880|7881|7882'")
        print("=== LISTENING PORTS ===")
        print(ports.strip())

        # Check nginx sites
        nginx = run(client, "grep -rnE '7880|livekit' /etc/nginx/ || true")
        print("=== NGINX CONFIG ===")
        print(nginx.strip())

        # Check /etc/livekit.yaml with secret masking
        yaml_content = run(client, "cat /etc/livekit.yaml")
        masked = []
        for line in yaml_content.splitlines():
            if any(k in line.lower() for k in ["secret", "key", "password", "token", "api"]):
                line = re.sub(r'(:\s*["\']?)[a-zA-Z0-9_\-\.]{6,}(["\']?)', r'\1***\2', line)
            masked.append(line)
        print("=== /etc/livekit.yaml (MASKED) ===")
        print("\n".join(masked))

        # Check ufw status
        ufw = run(client, "ufw status verbose || true")
        print("=== UFW STATUS ===")
        print(ufw.strip())

    finally:
        client.close()

if __name__ == "__main__":
    main()
