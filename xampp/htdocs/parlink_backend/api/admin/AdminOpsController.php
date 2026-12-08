<?php

declare(strict_types=1);

namespace Parlink\Api\Admin;

use Parlink\Core\Response;
use Parlink\Services\AdminAuditService;
use Parlink\Utils\Request;

final class AdminOpsController
{
    public function __construct(private readonly AdminAuditService $audit)
    {
    }

    public function auditLogs(array $user): void
    {
        Response::success($this->audit->list(Request::query() ?? []));
    }

    public function securityOverview(array $user): void
    {
        Response::success(['security' => $this->audit->securityOverview()]);
    }
}
