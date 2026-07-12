<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RepositoryItemAuthor extends Model
{
    protected $fillable = ['repository_item_id', 'name', 'email', 'is_primary'];

    protected function casts(): array
    {
        return ['is_primary' => 'boolean'];
    }

    public function repositoryItem(): BelongsTo
    {
        return $this->belongsTo(RepositoryItem::class);
    }
}
