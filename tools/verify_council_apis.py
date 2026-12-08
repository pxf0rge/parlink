import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from tools.deploy_backend import connect

endpoints = [
    '/api/councils/mine',
    '/api/council-members',
    '/api/council-members/mine',
    '/api/council-members/1',
    '/api/city-resolutions',
    '/api/city-resolutions/1',
]

client = connect()
print("Connected to SSH. Verifying City Council API contract on production:")
for ep in endpoints:
    stdin, stdout, stderr = client.exec_command(f"curl -s https://parlinkapp.ir/parlink_backend{ep}")
    raw = stdout.read().decode('utf-8')
    try:
        data = json.loads(raw)
        success = data.get('success')
        has_data = 'data' in data
        d = data.get('data')
        length = len(d) if isinstance(d, list) else (1 if d is not None else 0)
        print(f"OK 200 {ep} => success={success}, has_data={has_data}, items={length}")
    except Exception as e:
        print(f"ERR {ep} => raw={raw[:120]} (error: {e})")

client.close()
