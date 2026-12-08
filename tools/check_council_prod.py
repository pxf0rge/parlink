import sys
import json
import paramiko

sys.stdout.reconfigure(encoding='utf-8')

with open(r'C:\Parlink\.deploy-secrets', 'r') as f:
    pwd = f.read().strip()

ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect('parlinkapp.ir', username='root', password=pwd, timeout=10)

test_script = """<?php
$app = require '/var/www/parlinkapp/parlink_backend/bootstrap.php';
$db = Parlink\\Core\\Database::connection($GLOBALS['config']);

$tables = ['councils', 'council_commissions', 'council_members', 'city_resolutions', 'council_member_follows'];
$res = [];
foreach ($tables as $t) {
    $c = $db->query("SELECT COUNT(*) FROM " . $t)->fetchColumn();
    $res[$t] = (int)$c;
}

$councils = $db->query("SELECT id, city_id, city_name, term_label, stats_cache FROM councils")->fetchAll(PDO::FETCH_ASSOC);
$commissions = $db->query("SELECT id, council_id, title, sort_order FROM council_commissions")->fetchAll(PDO::FETCH_ASSOC);
$members = $db->query("SELECT id, full_name, role, district, commission FROM council_members LIMIT 10")->fetchAll(PDO::FETCH_ASSOC);
$resolutions = $db->query("SELECT id, title, status, category, date_label FROM city_resolutions LIMIT 10")->fetchAll(PDO::FETCH_ASSOC);

echo json_encode([
    'counts' => $res,
    'councils' => $councils,
    'commissions' => $commissions,
    'members_sample' => $members,
    'resolutions_sample' => $resolutions,
], JSON_UNESCAPED_UNICODE);
"""

sftp = ssh.open_sftp()
with sftp.file('/tmp/check_council_db.php', 'w') as f:
    f.write(test_script)
sftp.close()

stdin, stdout, stderr = ssh.exec_command('php /tmp/check_council_db.php')
out = stdout.read().decode('utf-8', errors='replace')
ssh.exec_command('rm -f /tmp/check_council_db.php')
ssh.close()

try:
    data = json.loads(out)
    print(json.dumps(data, indent=2, ensure_ascii=False))
except Exception as e:
    print(f"Error parsing json: {e}\nRaw output:\n{out}")
