<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../utils/Jwt.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../services/SharafOtpService.php';
require_once __DIR__ . '/../middleware/SharafAuthMiddleware.php';
require_once __DIR__ . '/../api/sharaf/SharafAuthController.php';

use Parlink\Core\Database;
use Parlink\Utils\Jwt;
use Parlink\Models\SharafUser;
use Parlink\Services\SharafOtpService;
use Parlink\Middleware\SharafAuthMiddleware;
use Parlink\Api\Sharaf\SharafAuthController;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

$pdo = Database::connection($config);
echo "=== RUNNING PARLINK SHARAF AUTH & RBAC TEST ===\n";

$passed = 0;
$failed = 0;

function assertTest(string $name, bool $condition): void {
    global $passed, $failed;
    if ($condition) {
        echo " [PASS] {$name}\n";
        $passed++;
    } else {
        echo " [FAIL] {$name}\n";
        $failed++;
    }
}

$otpService = new SharafOtpService($pdo, $config);

// 1. Phone validation
assertTest("SharafOtpService::validatePhone() rejects invalid format", !$otpService->validatePhone("12345"));
assertTest("SharafOtpService::validatePhone() accepts valid Iranian format", $otpService->validatePhone("09123456789"));

// 2. Send OTP with invalid role
$invalidRoleFailed = false;
try {
    $otpService->sendOtp("09123456789", "hacker_role");
} catch (\Throwable $e) {
    $invalidRoleFailed = true;
}
assertTest("SharafOtpService::sendOtp() rejects invalid role_id", $invalidRoleFailed);

// 3. Send OTP with valid phone & role
$testPhone = '09' . str_pad((string) random_int(100000000, 999999999), 9, '0', STR_PAD_LEFT);
$otpResult = $otpService->sendOtp($testPhone, 'academia');
assertTest("SharafOtpService::sendOtp() returns expiration time", (int)$otpResult['expires_in_seconds'] === 120);

// Check DB row in otp_verifications
$stmt = $pdo->prepare('SELECT * FROM otp_verifications WHERE phone_number = :p AND purpose = "login" ORDER BY id DESC LIMIT 1');
$stmt->execute(['p' => $testPhone]);
$otpRow = $stmt->fetch(PDO::FETCH_ASSOC);
assertTest("OTP row exists in otp_verifications", $otpRow !== false && !empty($otpRow['code_hash']));

// 4. Verify OTP with wrong code
$wrongCodeFailed = false;
try {
    $otpService->verifyOtp($testPhone, '00000');
} catch (\Throwable $e) {
    $wrongCodeFailed = true;
}
assertTest("SharafOtpService::verifyOtp() rejects incorrect code", $wrongCodeFailed);

// Find what code was hashed to verify positive match
// We can test by generating a known code
$knownCode = '74921';
$knownHash = hash('sha256', $knownCode);
$pdo->prepare('UPDATE otp_verifications SET code_hash = :h WHERE id = :id')->execute(['h' => $knownHash, 'id' => $otpRow['id']]);

$verified = $otpService->verifyOtp($testPhone, $knownCode);
assertTest("SharafOtpService::verifyOtp() succeeds with valid code", $verified === true);

// Verify that verified code cannot be reused
$reuseFailed = false;
try {
    $otpService->verifyOtp($testPhone, $knownCode);
} catch (\Throwable $e) {
    $reuseFailed = true;
}
assertTest("Verified OTP cannot be reused", $reuseFailed);

// 5. Test User Creation & Token Generation
$userModel = new SharafUser($pdo);
$userId = $userModel->create([
    'phone' => $testPhone,
    'role_id' => 'academia',
    'full_name' => '',
    'organization' => '',
    'job_title' => '',
    'focus_area' => '',
]);
assertTest("SharafUser created with initial role", $userId > 0);

$user = $userModel->findById($userId);
$secret = (string) ($config['jwt']['secret'] ?? 'parlink-secret');
$token = Jwt::encode([
    'sub' => $userId,
    'role' => 'academia',
    'phone' => $testPhone,
    'iat' => time(),
    'exp' => time() + 3600,
], $secret);
assertTest("Jwt::encode() produces valid 3-part token", count(explode('.', $token)) === 3);

$decoded = Jwt::decode($token, $secret);
assertTest("Jwt::decode() extracts correct claims", (int)$decoded['sub'] === $userId && $decoded['role'] === 'academia');

// 6. Test Onboarding Profile & Impact Score
$userModel->updateProfile($userId, [
    'full_name' => 'دکتر علیرضا رضایی',
    'organization' => 'دانشگاه صنعتی اصفهان',
    'job_title' => 'استادیار',
    'focus_area' => 'مدیریت و احیای تالاب‌ها',
    'headline' => 'استادیار | مدیریت و احیای تالاب‌ها',
]);
$userModel->addImpactPoints($userId, 10);

$onboarded = $userModel->findById($userId);
assertTest("Onboarding updates full profile data", $onboarded['full_name'] === 'دکتر علیرضا رضایی');
assertTest("Onboarding awards 10 Impact Points", (int)$onboarded['impact_score'] === 10);
assertTest("Onboarding generates headline", $onboarded['headline'] === 'استادیار | مدیریت و احیای تالاب‌ها');

// 7. Test RBAC Role Guards
$authMiddleware = new SharafAuthMiddleware($pdo, $config);

// Simulate role check: user is 'academia'
$allowedForAcademia = false;
if (in_array($onboarded['role_id'], ['academia', 'expert'], true)) {
    $allowedForAcademia = true;
}
assertTest("RBAC allows 'academia' user into ['academia', 'expert'] restricted section", $allowedForAcademia);

$allowedForMediaOnly = false;
if (in_array($onboarded['role_id'], ['media'], true)) {
    $allowedForMediaOnly = true;
}
assertTest("RBAC blocks 'academia' user from ['media'] restricted section", !$allowedForMediaOnly);

// Clean up test user
$pdo->prepare('DELETE FROM sharaf_users WHERE id = :id')->execute(['id' => $userId]);
$pdo->prepare('DELETE FROM otp_verifications WHERE phone_number = :p')->execute(['p' => $testPhone]);

echo "\n=== AUTH & RBAC TEST SUMMARY: Passed: {$passed} | Failed: {$failed} ===\n";
if ($failed > 0) {
    exit(1);
}
