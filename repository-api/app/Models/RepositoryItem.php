<?php

namespace App\Models;

use App\Enums\ItemStatus;
use App\Enums\Visibility;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class RepositoryItem extends Model
{
    protected $fillable = [
        'user_id', 'category_id', 'title', 'slug', 'abstract',
        'file_path', 'file_name', 'file_size', 'mime_type', 'thumbnail_path',
        'year', 'language', 'visibility', 'status', 'view_count', 'download_count', 'published_at',
    ];

    protected function casts(): array
    {
        return [
            'status' => ItemStatus::class,
            'visibility' => Visibility::class,
            'published_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function authors(): HasMany
    {
        return $this->hasMany(RepositoryItemAuthor::class);
    }

    public function tags(): BelongsToMany
    {
        return $this->belongsToMany(Tag::class);
    }

    public function reviews(): HasMany
    {
        return $this->hasMany(Review::class);
    }

    public function favorites(): HasMany
    {
        return $this->hasMany(Favorite::class);
    }

    public function downloads(): HasMany
    {
        return $this->hasMany(Download::class);
    }
}
