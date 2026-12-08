<?php

declare(strict_types=1);

return [
    'app' => [
        'name' => 'Parlink API',
        'env' => 'local',
        'debug' => true,
        'timezone' => 'Asia/Tehran',
    ],
    'database' => [
        'host' => '127.0.0.1',
        'port' => 3306,
        'name' => 'parlink',
        'username' => 'root',
        'password' => '',
        'charset' => 'utf8mb4',
    ],
    'public' => [
        'base_url' => 'http://127.0.0.1/parlink_backend',
        'mount_path' => '/parlink_backend',
    ],
    'jwt' => [
        'secret' => 'parlink-local-dev-secret-change-in-production-32chars',
        'access_ttl_seconds' => 3600,
        'refresh_ttl_seconds' => 2592000,
    ],
    'cors' => [
        'allowed_origins' => ['*'],
        'allowed_methods' => ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
        'allowed_headers' => ['Content-Type', 'Authorization', 'Accept', 'X-Requested-With'],
        'max_age' => 86400,
    ],
    'security' => [
        'otp' => [
            'length' => 5,
            'ttl_seconds' => 300,
            'resend_cooldown_seconds' => 60,
            'max_attempts' => 5,
            'expose_code_in_response' => false,
        ],
        'registration_session_ttl_seconds' => 1800,
    ],
    'google' => [
        'client_ids' => [
            // Web client (used as serverClientId / ID token audience)
            '161391832275-qqmnbcs450fa1989ahc45khfnd3sngtb.apps.googleusercontent.com',
            // Android client
            '161391832275-s01a28mki8qpi42477fhb808bnljpudj.apps.googleusercontent.com',
        ],
    ],
    'laws' => [
        'source_base' => 'https://rc.majlis.ir',
        // کف تاریخ برای نمایش در اپ؛ همگام‌سازی زنده همچنان می‌تواند محدود باشد.
        'min_jalali_date' => '1200/01/01',
        // فقط برای scraper زنده: از این تاریخ به قبل را هنگام sync رد می‌کند.
        'sync_min_jalali_date' => '1405/01/01',
        'max_pages' => 50,
        'request_delay_ms' => 800,
        'cron_token' => 'parlink-local-laws-cron',
        'browser_headed' => true,
    ],
    'representatives' => [
        'source_base' => 'https://rc.majlis.ir',
        // 36 = دوره دوازدهم در سامانه مرکز پژوهش‌ها
        'period_no' => 36,
        'max_pages' => 40,
        'request_delay_ms' => 600,
        'cron_token' => 'parlink-local-reps-cron',
    ],
    'ai' => [
        'enabled' => true,
        'provider' => 'nvidia_nemotron',
        'api_key' => getenv('AI_UPSTREAM_KEY') ?: '',
        'base_url' => getenv('AI_UPSTREAM_URL') ?: 'https://nproxy.pxforge.workers.dev/v1',
        'model' => 'nvidia/nemotron-3.5-lightning-30b-a3b',
        'temperature' => 0.3,
        'max_tokens' => 2048,
        'max_input_chars' => 14000,
        'timeout_seconds' => 120,
        'max_retries' => 2,
        'request_delay_ms' => 1500,
    ],
    'sms' => [
        'provider' => 'mock',
        'api_key' => '',
        'template_id' => 752381,
        'parameter_name' => 'CODE',
        'api_url' => 'https://api.sms.ir/v1/send/verify',
    ],
    'livekit' => [
        // سرور SFU پخش زنده (تصویر/صدا). ترافیک مدیا از PHP عبور نمی‌کند؛
        // بک‌اند فقط توکن اتصال صادر می‌کند و رویداد پایان روم را می‌گیرد.
        'enabled' => true,
        'url' => 'wss://parlinkapp.ir',
        'api_key' => getenv('LIVEKIT_API_KEY') ?: '',
        'api_secret' => getenv('LIVEKIT_API_SECRET') ?: '',
        'webhook_secret' => getenv('LIVEKIT_WEBHOOK_SECRET') ?: '',
        'token_ttl_seconds' => 3600,
    ],
];
