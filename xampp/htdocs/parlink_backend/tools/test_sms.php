<?php

declare(strict_types=1);

$apiKey = 'WtpiVN8d7PD9enP9hR2TqbyyAijhBa8ABEI7ExfxMobh4Oq3';
$payload = json_encode([
    'mobile' => '9013207143',
    'templateId' => 752381,
    'parameters' => [['name' => 'CODE', 'value' => '999888']],
], JSON_UNESCAPED_UNICODE);

$ch = curl_init('https://api.sms.ir/v1/send/verify');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_POST => true,
    CURLOPT_POSTFIELDS => $payload,
    CURLOPT_HTTPHEADER => [
        'Content-Type: application/json',
        'Accept: application/json',
        'X-API-KEY: ' . $apiKey,
    ],
    CURLOPT_TIMEOUT => 20,
    CURLOPT_CONNECTTIMEOUT => 10,
    CURLOPT_SSL_VERIFYPEER => true,
]);

$responseBody = curl_exec($ch);
$httpCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
$curlError = curl_error($ch);
$curlErrno = curl_errno($ch);
curl_close($ch);

header('Content-Type: application/json; charset=utf-8');
echo json_encode([
    'httpCode' => $httpCode,
    'curlError' => $curlError,
    'curlErrno' => $curlErrno,
    'response' => json_decode($responseBody ?: 'null', true),
    'raw' => $responseBody,
], JSON_UNESCAPED_UNICODE);
