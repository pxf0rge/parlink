<?php

declare(strict_types=1);

namespace Parlink\Api\Health;

use Parlink\Core\Response;

final class HealthController
{
    public function check(): void
    {
        Response::success([
            'status' => 'ok',
            'service' => 'parlink-api',
            'time' => date('c'),
        ]);
    }
}
