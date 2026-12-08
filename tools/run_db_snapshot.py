import sys
from pathlib import Path

sys.path.insert(0, r"c:\Parlink")
import tools.deploy_backend as d

sys.stdout.reconfigure(encoding="utf-8")
c = d.connect()

php_code = """
$config = require '/var/www/parlinkapp/parlink_backend/config/config.php';
$localConfigPath = '/var/www/parlinkapp/parlink_backend/config/config.local.php';
if (is_file($localConfigPath)) {
    $config = array_replace_recursive($config, require $localConfigPath);
}
$dbConfig = $config['database'] ?? $config['db'] ?? [];
$host = $dbConfig['host'] ?? '127.0.0.1';
$port = (int)($dbConfig['port'] ?? 3306);
$dbname = $dbConfig['name'] ?? 'parlink';
$user = $dbConfig['username'] ?? $dbConfig['user'] ?? 'root';
$pass = $dbConfig['password'] ?? $dbConfig['pass'] ?? '';
$charset = $dbConfig['charset'] ?? 'utf8mb4';

$dsn = "mysql:host={$host};port={$port};dbname={$dbname};charset={$charset}";
$pdo = new PDO($dsn, $user, $pass, [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
]);

$tables = [
    'users',
    'representatives',
    'laws',
    'suggestions',
    'council_members',
    'city_resolutions',
    'reward_offers',
    'meetings',
    'virtual_sessions',
    'user_notifications',
];

echo "TABLE_SNAPSHOT_START\\n";
foreach ($tables as $t) {
    try {
        $stmt = $pdo->query("SELECT COUNT(*) FROM `{$t}`");
        $cnt = $stmt->fetchColumn();
        echo "{$t}:{$cnt}\\n";
    } catch (Exception $e) {
        echo "{$t}:ERROR:{$e->getMessage()}\\n";
    }
}
echo "TABLE_SNAPSHOT_END\\n";
"""

res = d.run(c, f"php -r {repr(php_code)}")
print(res)
c.close()
