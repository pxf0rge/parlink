<?php

declare(strict_types=1);

/**
 * بررسی امنیتی سریع فاز ۶:
 * - GET سطح شهروند نباید کلید درست / is_correct / explanation افشا کند
 * - ادمین بدون نقش admin باید 403 بگیرد
 *
 * اجرا: php tools/qa_law_game_security.php
 */

$base = getenv('PARLINK_API_BASE') ?: 'http://127.0.0.1/parlink_backend';

function httpJson(string $method, string $url, ?array $body = null, ?string $token = null): array
{
    $ch = curl_init($url);
    $headers = ['Accept: application/json', 'Content-Type: application/json'];
    if ($token) {
        $headers[] = 'Authorization: Bearer ' . $token;
    }
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CUSTOMREQUEST => $method,
        CURLOPT_HTTPHEADER => $headers,
        CURLOPT_POSTFIELDS => $body === null ? null : json_encode($body, JSON_UNESCAPED_UNICODE),
        CURLOPT_TIMEOUT => 20,
    ]);
    $raw = curl_exec($ch);
    $code = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);
    $json = json_decode((string) $raw, true);
    return ['status' => $code, 'json' => is_array($json) ? $json : [], 'raw' => (string) $raw];
}

function otpLogin(string $base, string $phone): string
{
    $send = httpJson('POST', $base . '/api/auth/otp/send', [
        'phoneNumber' => $phone,
        'purpose' => 'login',
    ]);
    $code = '12345';
    $verify = httpJson('POST', $base . '/api/auth/otp/verify', [
        'phoneNumber' => $phone,
        'code' => $code,
        'purpose' => 'login',
    ]);
    $token = (string) ($verify['json']['accessToken'] ?? '');
    if ($token === '') {
        throw new RuntimeException('توکن نگرفتیم برای ' . $phone);
    }
    return $token;
}

$fail = 0;
try {
    $citizen = otpLogin($base, '09125556677');
    $overview = httpJson('GET', $base . '/api/law-game', null, $citizen);
    if (($overview['json']['success'] ?? false) !== true) {
        throw new RuntimeException('overview ناموفق');
    }
    $levelId = null;
    foreach ($overview['json']['categories'] ?? [] as $cat) {
        foreach ($cat['levels'] ?? [] as $level) {
            if (!empty($level['id'])) {
                $levelId = (int) $level['id'];
                break 2;
            }
        }
    }
    // fallback: categories may nest differently
    if ($levelId === null) {
        foreach ($overview['json']['categories'] ?? [] as $cat) {
            $cid = (int) ($cat['id'] ?? 0);
            if ($cid <= 0) continue;
            $detail = httpJson('GET', $base . '/api/law-game/categories/' . $cid, null, $citizen);
            foreach ($detail['json']['levels'] ?? [] as $level) {
                if (!empty($level['id']) && empty($level['isLocked'])) {
                    $levelId = (int) $level['id'];
                    break 2;
                }
            }
            foreach ($detail['json']['levels'] ?? [] as $level) {
                if (!empty($level['id'])) {
                    $levelId = (int) $level['id'];
                    break 2;
                }
            }
        }
    }
    if ($levelId === null) {
        throw new RuntimeException('سطح قابل تست پیدا نشد');
    }

    $level = httpJson('GET', $base . '/api/law-game/levels/' . $levelId, null, $citizen);
    $blob = json_encode($level['json'], JSON_UNESCAPED_UNICODE);
    foreach (['correctKey', 'is_correct', 'isCorrect', 'answer_keys', 'correct_payload'] as $needle) {
        if (stripos((string) $blob, $needle) !== false) {
            echo "FAIL: افشای احتمالی «{$needle}» در GET level\n";
            $fail++;
        }
    }
    foreach ($level['json']['questions'] ?? [] as $q) {
        if (array_key_exists('explanation', $q) && $q['explanation'] !== null && $q['explanation'] !== '') {
            echo "FAIL: explanation در GET قبل از check نباید پر باشد\n";
            $fail++;
            break;
        }
        foreach ($q['options'] ?? [] as $opt) {
            if (array_key_exists('isCorrect', $opt) || array_key_exists('is_correct', $opt)) {
                echo "FAIL: isCorrect روی option عمومی\n";
                $fail++;
                break 2;
            }
        }
    }
    echo $fail === 0 ? "OK: GET level بدون افشای کلید\n" : '';

    $adminBlocked = httpJson('GET', $base . '/api/admin/law-game/tree', null, $citizen);
    if ($adminBlocked['status'] !== 403) {
        echo "FAIL: citizen باید 403 روی admin بگیرد، گرفت {$adminBlocked['status']}\n";
        $fail++;
    } else {
        echo "OK: citizen → admin 403\n";
    }

    $admin = otpLogin($base, '09121111111');
    $tree = httpJson('GET', $base . '/api/admin/law-game/tree', null, $admin);
    if (($tree['json']['success'] ?? false) !== true) {
        echo "FAIL: admin tree\n";
        $fail++;
    } else {
        echo "OK: admin tree\n";
    }
} catch (Throwable $e) {
    echo 'ERROR: ' . $e->getMessage() . "\n";
    $fail++;
}

exit($fail > 0 ? 1 : 0);
