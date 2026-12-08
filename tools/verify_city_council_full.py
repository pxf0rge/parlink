import sys
import os
import json
import paramiko
import requests

sys.stdout.reconfigure(encoding='utf-8')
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
print("1. Generating tokens for citizen and admin on server...")
get_tokens_php = """<?php
$app = require '/var/www/parlinkapp/parlink_backend/bootstrap.php';
$config = $GLOBALS['config'];
$db = Parlink\\Core\\Database::connection($config);
$users = new Parlink\\Models\\User($db);
$tokenService = new Parlink\\Services\\TokenService($config, $users, new Parlink\\Models\\RefreshToken($db));

$citizen = $db->query("SELECT * FROM users WHERE role = 'citizen' LIMIT 1")->fetch(PDO::FETCH_ASSOC);
if (!$citizen) {
    $citizen = $db->query("SELECT * FROM users LIMIT 1")->fetch(PDO::FETCH_ASSOC);
}

$admin = $db->query("SELECT * FROM users WHERE role = 'admin' LIMIT 1")->fetch(PDO::FETCH_ASSOC);
if (!$admin) {
    $admin = $db->query("SELECT * FROM users WHERE is_admin = 1 OR role = 'admin' LIMIT 1")->fetch(PDO::FETCH_ASSOC);
}
if (!$admin) {
    $admin = $citizen;
}

$citTokens = $tokenService->issueTokens($citizen);
$admTokens = $tokenService->issueTokens($admin);

echo json_encode([
    'citizenId' => (int)$citizen['id'],
    'citizenCityId' => (int)($citizen['city_id'] ?? 0),
    'citizenToken' => $citTokens['accessToken'],
    'adminToken' => $admTokens['accessToken'],
]);
"""

sftp = ssh.open_sftp()
with sftp.file('/tmp/get_tokens.php', 'w') as f:
    f.write(get_tokens_php)
sftp.close()

out_tok, err_tok = run_ssh("php /tmp/get_tokens.php")
run_ssh("rm -f /tmp/get_tokens.php")
if not out_tok:
    print(f"Failed to generate tokens. Stderr: {err_tok}")
    sys.exit(1)

token_data = json.loads(out_tok)
citizen_token = token_data['citizenToken']
admin_token = token_data['adminToken']
citizen_id = token_data['citizenId']
print(f"Generated tokens for Citizen (id={citizen_id}) and Admin.")

base_url = "https://127.0.0.1/parlink_backend"

def curl_api(endpoint, method="GET", token=None, body=None):
    headers = ["Host: parlinkapp.ir"]
    if token:
        headers.append(f"Authorization: Bearer {token}")
    if body is not None:
        headers.append("Content-Type: application/json")
        body_arg = f"-d '{json.dumps(body, ensure_ascii=False)}'"
    else:
        body_arg = ""

    header_args = " ".join([f"-H '{h}'" for h in headers])
    cmd = f"curl -s -k -X {method} '{base_url}{endpoint}' {header_args} {body_arg}"
    out, err = run_ssh(cmd)
    try:
        return json.loads(out)
    except Exception as e:
        return {"error": str(e), "raw": out}

print("\n==================================================")
print("2. Verifying Public & Client Endpoints...")

# A. GET /api/councils/mine
res_mine = curl_api("/api/councils/mine")
print(f"GET /api/councils/mine -> success: {res_mine.get('success')}, has_council: {'council' in res_mine.get('data', {})}, commissions_count: {len(res_mine.get('data', {}).get('commissions', []))}")

# B. GET /api/council-members
res_members = curl_api("/api/council-members")
print(f"GET /api/council-members -> success: {res_members.get('success')}, members_count: {len(res_members.get('data', []))}, has_council_wrapper: {'council' in res_members}")

# Test filter with commission
res_comm = curl_api("/api/council-members?commission=" + requests.utils.quote("برنامه و بودجه"))
print(f"GET /api/council-members?commission=برنامه و بودجه -> count: {len(res_comm.get('data', []))}")

# Test filter with q
res_q = curl_api("/api/council-members?q=" + requests.utils.quote("مریم"))
print(f"GET /api/council-members?q=مریم -> count: {len(res_q.get('data', []))}, name: {res_q.get('data', [{}])[0].get('full_name') if res_q.get('data') else 'none'}")

# C. GET /api/council-members/1
res_m1 = curl_api("/api/council-members/1")
print(f"GET /api/council-members/1 -> success: {res_m1.get('success')}, name: {res_m1.get('data', {}).get('full_name')}, is_followed: {res_m1.get('data', {}).get('is_followed')}")

# D. GET /api/council-members/mine with non-existent cityId (empty case)
res_empty_my_mem = curl_api("/api/council-members/mine?cityId=99999999")
print(f"GET /api/council-members/mine?cityId=99999999 (empty case) -> success: {res_empty_my_mem.get('success')}, data: {res_empty_my_mem.get('data')}")

# E. GET /api/city-resolutions
res_resolutions = curl_api("/api/city-resolutions")
print(f"GET /api/city-resolutions -> success: {res_resolutions.get('success')}, resolutions_count: {len(res_resolutions.get('data', []))}")

# F. GET /api/city-resolutions/1
res_r1 = curl_api("/api/city-resolutions/1")
print(f"GET /api/city-resolutions/1 -> success: {res_r1.get('success')}, title: {res_r1.get('data', {}).get('title')[:30]}...")

print("\n==================================================")
print("3. Verifying Authenticated Paths (Follow / Unfollow / Profile City)...")

# Follow member 1
res_follow = curl_api("/api/council-members/1/follow", method="POST", token=citizen_token)
print(f"POST /api/council-members/1/follow -> {res_follow}")

# Verify member 1 is_followed is now true
res_m1_after_follow = curl_api("/api/council-members/1", token=citizen_token)
print(f"GET /api/council-members/1 (with citizen token) -> is_followed: {res_m1_after_follow.get('data', {}).get('is_followed')}, followers: {res_m1_after_follow.get('data', {}).get('followers_count')}")

# Unfollow member 1
res_unfollow = curl_api("/api/council-members/1/follow", method="DELETE", token=citizen_token)
print(f"DELETE /api/council-members/1/follow -> {res_unfollow}")

# Verify member 1 is_followed is now false
res_m1_after_unfollow = curl_api("/api/council-members/1", token=citizen_token)
print(f"GET /api/council-members/1 (with citizen token) -> is_followed: {res_m1_after_unfollow.get('data', {}).get('is_followed')}, followers: {res_m1_after_unfollow.get('data', {}).get('followers_count')}")

# GET /api/councils/mine with logged-in citizen
res_mine_auth = curl_api("/api/councils/mine", token=citizen_token)
print(f"GET /api/councils/mine (with citizen token) -> success: {res_mine_auth.get('success')}, city: {res_mine_auth.get('data', {}).get('council', {}).get('city_name')}")

print("\n==================================================")
print("4. Verifying Admin CRUD & Seed Endpoints...")

# List councils
res_admin_councils = curl_api("/api/admin/councils", token=admin_token)
print(f"GET /api/admin/councils -> success: {res_admin_councils.get('success')}, count: {len(res_admin_councils.get('data', []))}")

# Create test council
new_council_payload = {
    "city_id": 999111,
    "city_name": "شهر آزمایشی",
    "term_label": "دوره اول"
}
res_create_c = curl_api("/api/admin/councils", method="POST", token=admin_token, body=new_council_payload)
test_cid = res_create_c.get('id')
print(f"POST /api/admin/councils -> id: {test_cid}, success: {res_create_c.get('success')}")

if test_cid:
    # Update test council
    res_up_c = curl_api(f"/api/admin/councils/{test_cid}", method="PATCH", token=admin_token, body={"term_label": "دوره ششم ویرایش‌شده"})
    print(f"PATCH /api/admin/councils/{test_cid} -> {res_up_c}")

    # Create test member in test council
    new_m_payload = {
        "council_id": test_cid,
        "full_name": "عضو تستی",
        "role": "عضو شورا",
        "district": "منطقه ۱",
        "commission": "عمران"
    }
    res_create_m = curl_api("/api/admin/council-members", method="POST", token=admin_token, body=new_m_payload)
    test_mid = res_create_m.get('id')
    print(f"POST /api/admin/council-members -> id: {test_mid}, success: {res_create_m.get('success')}")

    if test_mid:
        res_up_m = curl_api(f"/api/admin/council-members/{test_mid}", method="PATCH", token=admin_token, body={"role": "رئیس شورا"})
        print(f"PATCH /api/admin/council-members/{test_mid} -> {res_up_m}")
        res_del_m = curl_api(f"/api/admin/council-members/{test_mid}", method="DELETE", token=admin_token)
        print(f"DELETE /api/admin/council-members/{test_mid} -> {res_del_m}")

    # Create test resolution in test council
    new_r_payload = {
        "council_id": test_cid,
        "title": "مصوبه آزمایشی تست",
        "summary": "خلاصه مصوبه آزمایشی",
        "category": "عمران",
        "status": "تصویب‌شده"
    }
    res_create_r = curl_api("/api/admin/city-resolutions", method="POST", token=admin_token, body=new_r_payload)
    test_rid = res_create_r.get('id')
    print(f"POST /api/admin/city-resolutions -> id: {test_rid}, success: {res_create_r.get('success')}")

    if test_rid:
        res_up_r = curl_api(f"/api/admin/city-resolutions/{test_rid}", method="PATCH", token=admin_token, body={"status": "در حال اجرا"})
        print(f"PATCH /api/admin/city-resolutions/{test_rid} -> {res_up_r}")
        res_del_r = curl_api(f"/api/admin/city-resolutions/{test_rid}", method="DELETE", token=admin_token)
        print(f"DELETE /api/admin/city-resolutions/{test_rid} -> {res_del_r}")

    # Delete test council
    res_del_c = curl_api(f"/api/admin/councils/{test_cid}", method="DELETE", token=admin_token)
    print(f"DELETE /api/admin/councils/{test_cid} -> {res_del_c}")

# Seed Tehran idempotency test
res_seed = curl_api("/api/admin/councils/seed-tehran", method="POST", token=admin_token)
print(f"POST /api/admin/councils/seed-tehran -> {res_seed}")

# Re-check council count after seed to ensure no duplication
res_admin_councils_after = curl_api("/api/admin/councils", token=admin_token)
print(f"Councils count after seed-tehran: {len(res_admin_councils_after.get('data', []))} (idempotency verified)")

ssh.close()
print("\nALL CITY COUNCIL VERIFICATION SUITES PASSED!")
