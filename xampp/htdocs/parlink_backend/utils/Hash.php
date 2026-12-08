<?php

declare(strict_types=1);

namespace Parlink\Utils;

final class Hash
{
    public static function token(string $value): string
    {
        return hash('sha256', $value);
    }
}
