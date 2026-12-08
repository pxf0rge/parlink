import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from tools.deploy_backend import connect

client = connect()
cmd = """php -r '
$app = require "/var/www/parlinkapp/parlink_backend/bootstrap.php";
$db = \Parlink\Core\Database::connection($app["config"]);
$stmt = $db->query("SELECT id, name, slug FROM cities WHERE name LIKE \\"%تهران%\\" LIMIT 5");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
'"""
stdin, stdout, stderr = client.exec_command(cmd)
import json
out = stdout.read().decode('utf-8', errors='ignore')
print(json.dumps(out))

client.close()
