<?php

namespace App\Models\Concerns;

use App\Models\AuditLog;

/** Writes every update of the model to audit_logs with before/after values (ERD §4.8). */
trait AuditsChanges
{
    protected static function bootAuditsChanges(): void
    {
        static::updated(function ($model) {
            $after = collect($model->getChanges())->except(['updated_at']);
            if ($after->isEmpty()) {
                return;
            }
            AuditLog::record(static::AUDIT_ACTION, $model, [
                'before' => collect($model->getOriginal())->only($after->keys())->all(),
                'after' => $after->all(),
            ]);
        });
    }
}
