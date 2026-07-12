<?php

namespace App\Services;

use App\Models\ActivityLog;
use App\Models\Notification;
use App\Models\User;

class ActivityService
{
    public static function log(?User $user, string $action, ?string $modelType = null, ?int $modelId = null, ?array $metadata = null): void
    {
        ActivityLog::create([
            'user_id' => $user?->id,
            'action' => $action,
            'model_type' => $modelType,
            'model_id' => $modelId,
            'metadata' => $metadata,
        ]);
    }

    public static function notify(User $user, string $type, string $title, string $body, ?array $data = null): Notification
    {
        return Notification::create([
            'user_id' => $user->id,
            'type' => $type,
            'title' => $title,
            'body' => $body,
            'data' => $data,
        ]);
    }
}
