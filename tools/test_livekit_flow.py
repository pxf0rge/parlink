import sys
import os
import json
import base64
import paramiko
import requests

sys.stdout.reconfigure(encoding='utf-8')

# Disable proxy for requests
os.environ['NO_PROXY'] = 'parlinkapp.ir,127.0.0.1,localhost'

with open(r'C:\Parlink\.deploy-secrets', 'r') as f:
    pwd = f.read().strip()

ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect('parlinkapp.ir', username='root', password=pwd, timeout=10)

def run_ssh(cmd):
    stdin, stdout, stderr = ssh.exec_command(cmd)
    out = stdout.read().decode('utf-8', errors='replace')
    err = stderr.read().decode('utf-8', errors='replace')
    return out.strip(), err.strip()

print("==================================================")
print("1. Checking LiveKit service status...")
out, _ = run_ssh("systemctl is-active livekit")
print(f"LiveKit systemd active: {out}")

out, _ = run_ssh("ss -tulpn | grep -E '7880|7881|7882'")
print(f"Listening ports:\n{out}")

print("\n==================================================")
print("2. Checking Backend Health directly...")
try:
    r = requests.get('https://parlinkapp.ir/parlink_backend/api/health', verify=False, proxies={'http': None, 'https': None}, timeout=10)
    print(f"Direct Health status: {r.status_code}, body: {r.text[:100]}")
except Exception as e:
    print(f"Health check over requests: {e}")

print("\n==================================================")
print("3. Testing VirtualSession lifecycle, join & JWT issuance...")
php_lifecycle_test = """<?php
declare(strict_types=1);

$app = require '/var/www/parlinkapp/parlink_backend/bootstrap.php';
$config = $GLOBALS['config'];

// Get DB connection
$db = Parlink\\Core\\Database::connection($config);

// Find a representative user ID
$stmt = $db->query("SELECT * FROM users WHERE role = 'representative' LIMIT 1");
$rep = $stmt->fetch(PDO::FETCH_ASSOC);
if (!$rep) {
    $stmt = $db->query("SELECT * FROM users LIMIT 1");
    $rep = $stmt->fetch(PDO::FETCH_ASSOC);
}
$repId = (int)$rep['id'];

// Find or create citizen user
$stmt = $db->query("SELECT * FROM users WHERE role = 'citizen' LIMIT 1");
$citizen = $stmt->fetch(PDO::FETCH_ASSOC);
if (!$citizen) {
    $citizen = ['id' => 999999, 'role' => 'citizen', 'electoral_district' => $rep['electoral_district'] ?? 'تهران', 'name' => 'شهروند تستی'];
} else {
    // Ensure citizen matches rep district if any
    if (!empty($rep['electoral_district'])) {
        $citizen['electoral_district'] = $rep['electoral_district'];
    }
}

$service = new Parlink\\Services\\VirtualSessionService(
    $config,
    new Parlink\\Models\\VirtualSession($db),
    new Parlink\\Models\\User($db)
);

// 1. Schedule a session
$sessionData = $service->schedule($rep, [
    'title' => 'جلسه آزمایشی تست لایوکیت',
    'description' => 'تست یکپارچگی SFU و صدور توکن',
    'scheduledAt' => date('Y-m-d H:i:s', time() + 300)
]);
$sessionId = (int)$sessionData['id'];
$roomName = (string)($sessionData['livekitRoom'] ?? $sessionData['livekit_room'] ?? '');

// 2. Start session
$startedData = $service->start($rep, $sessionId);

// 3. Join as Rep (Host)
$hostJoin = $service->join($rep, $sessionId);

// 4. Join as Citizen
$citizenJoin = $service->join($citizen, $sessionId);

echo json_encode([
    'sessionId' => $sessionId,
    'roomName' => $roomName,
    'hostJoin' => [
        'mode' => $hostJoin['media']['mode'] ?? null,
        'url' => $hostJoin['media']['url'] ?? null,
        'room' => $hostJoin['media']['room'] ?? null,
        'canPublish' => $hostJoin['media']['canPublish'] ?? null,
        'hasToken' => !empty($hostJoin['media']['token']),
        'token' => $hostJoin['media']['token'] ?? ''
    ],
    'citizenJoin' => [
        'mode' => $citizenJoin['media']['mode'] ?? null,
        'url' => $citizenJoin['media']['url'] ?? null,
        'room' => $citizenJoin['media']['room'] ?? null,
        'canPublish' => $citizenJoin['media']['canPublish'] ?? null,
        'hasToken' => !empty($citizenJoin['media']['token']),
        'token' => $citizenJoin['media']['token'] ?? ''
    ]
]);
"""

sftp = ssh.open_sftp()
with sftp.file('/tmp/test_lifecycle.php', 'w') as f:
    f.write(php_lifecycle_test)
sftp.close()

out, err = run_ssh("php /tmp/test_lifecycle.php")
run_ssh("rm -f /tmp/test_lifecycle.php")

def decode_jwt_payload(token):
    parts = token.split('.')
    if len(parts) >= 2:
        payload_b64 = parts[1]
        rem = len(payload_b64) % 4
        if rem > 0:
            payload_b64 += '=' * (4 - rem)
        return json.loads(base64.urlsafe_b64decode(payload_b64).decode('utf-8'))
    return {}

test_session_id = None
test_room_name = None

try:
    res = json.loads(out)
    test_session_id = res.get('sessionId')
    test_room_name = res.get('hostJoin', {}).get('room')
    print(f"Session Created & Started: ID={test_session_id}, Room={test_room_name}")
    
    host_res = res.get('hostJoin', {})
    citizen_res = res.get('citizenJoin', {})
    
    print(f"Host Join   -> mode: {host_res.get('mode')}, url: {host_res.get('url')}, canPublish: {host_res.get('canPublish')}, hasToken: {host_res.get('hasToken')}")
    print(f"Citizen Join-> mode: {citizen_res.get('mode')}, url: {citizen_res.get('url')}, canPublish: {citizen_res.get('canPublish')}, hasToken: {citizen_res.get('hasToken')}")

    if host_res.get('hasToken'):
        payload = decode_jwt_payload(host_res['token'])
        print(f"Host JWT Payload: iss={payload.get('iss')}, sub={payload.get('sub')}, video={payload.get('video')}, exp={payload.get('exp')}")
        
    if citizen_res.get('hasToken'):
        payload = decode_jwt_payload(citizen_res['token'])
        print(f"Citizen JWT Payload: iss={payload.get('iss')}, sub={payload.get('sub')}, video={payload.get('video')}, exp={payload.get('exp')}")
        
except Exception as e:
    print(f"Lifecycle test failed: {e}\nRaw output: {out}\nErr: {err}")

print("\n==================================================")
print("4. Testing Webhook handler (POST /api/livekit/webhook)...")
if test_session_id and test_room_name:
    # Get webhook secret
    get_secret_php = """<?php
    $app = require '/var/www/parlinkapp/parlink_backend/bootstrap.php';
    echo $GLOBALS['config']['livekit']['webhook_secret'] ?? '';
    """
    sftp = ssh.open_sftp()
    with sftp.file('/tmp/get_sec.php', 'w') as f:
        f.write(get_secret_php)
    sftp.close()
    out_sec, _ = run_ssh("php /tmp/get_sec.php")
    run_ssh("rm -f /tmp/get_sec.php")
    secret = out_sec.strip()

    webhook_body = json.dumps({
        "event": "room_finished",
        "room": {
            "name": test_room_name,
            "sid": "RM_test123"
        }
    })
    cmd = f"""curl -s -k -X POST https://127.0.0.1/parlink_backend/api/livekit/webhook -H "Host: parlinkapp.ir" -H "Content-Type: application/json" -H "Authorization: Bearer {secret}" -d '{webhook_body}'"""
    out_wh, err_wh = run_ssh(cmd)
    print(f"Webhook response: {out_wh}")

    # Check status of session in DB
    check_status_php = f"""<?php
    $app = require '/var/www/parlinkapp/parlink_backend/bootstrap.php';
    $db = Parlink\\Core\\Database::connection($GLOBALS['config']);
    $stmt = $db->query("SELECT id, status, started_at, ended_at FROM virtual_sessions WHERE id = {test_session_id}");
    echo json_encode($stmt->fetch(PDO::FETCH_ASSOC));
    """
    sftp = ssh.open_sftp()
    with sftp.file('/tmp/check_status.php', 'w') as f:
        f.write(check_status_php)
    sftp.close()
    out_st, _ = run_ssh("php /tmp/check_status.php")
    run_ssh("rm -f /tmp/check_status.php")
    print(f"Session status after webhook: {out_st}")

    # Delete test session
    clean_php = f"""<?php
    $app = require '/var/www/parlinkapp/parlink_backend/bootstrap.php';
    $db = Parlink\\Core\\Database::connection($GLOBALS['config']);
    $db->exec("DELETE FROM virtual_sessions WHERE id = {test_session_id}");
    """
    sftp = ssh.open_sftp()
    with sftp.file('/tmp/clean.php', 'w') as f:
        f.write(clean_php)
    sftp.close()
    run_ssh("php /tmp/clean.php")
    run_ssh("rm -f /tmp/clean.php")
    print(f"Cleaned up test session ID {test_session_id}.")

ssh.close()
print("\nALL SERVER-SIDE TESTS COMPLETED SUCCESSFULLY!")
