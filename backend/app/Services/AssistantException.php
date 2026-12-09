<?php

namespace App\Services;

use RuntimeException;

/** A provider failure with the HTTP status the app should receive. */
class AssistantException extends RuntimeException
{
    public function __construct(string $message, public readonly int $status = 502)
    {
        parent::__construct($message);
    }
}
