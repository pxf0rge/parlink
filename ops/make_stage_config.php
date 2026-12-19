<?php
declare(strict_types=1);

$targetDb = getenv('TEST_DB');
$stageRoot = getenv('STAGE_BACKEND');
if (!$targetDb || !$stageRoot) {
    fwrite(STDERR, "TEST_DB and STAGE_BACKEND are required\n");
    exit(1);
}
if ($targetDb === 'parlink') {
    fwrite(STDERR, "Refusing to point staging config at production parlink\n");
    exit(1);
}
$prodPath = '/var/www/parlinkapp/parlink_backend/config/config.local.php';
$cfg = require $prodPath;
if (!is_array($cfg)) {
    fwrite(STDERR, "Production config did not return an array\n");
    exit(1);
}
$cfg['database']['name'] = $targetDb;
$cfg['app']['env'] = 'staging';
$cfg['app']['debug'] = false;
$out = $stageRoot . '/config/config.local.php';
file_put_contents($out, "<?php\ndeclare(strict_types=1);\nreturn " . var_export($cfg, true) . ";\n");
chmod($out, 0600);
echo "Wrote staging config for DB={$targetDb}\n";
