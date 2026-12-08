<?php

declare(strict_types=1);

namespace Parlink\Services;

use RuntimeException;

final class ValidationException extends RuntimeException
{
    public function __construct(
        private readonly string $errorCode,
        private readonly array $errors
    ) {
        parent::__construct('Validation failed.');
    }

    public function errorCode(): string
    {
        return $this->errorCode;
    }

    public function errors(): array
    {
        return $this->errors;
    }
}
