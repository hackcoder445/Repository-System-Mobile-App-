<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/** @mixin \App\Models\RepositoryItem */
class RepositoryItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'slug' => $this->slug,
            'abstract' => $this->abstract,
            'file_name' => $this->file_name,
            'file_size' => $this->file_size,
            'mime_type' => $this->mime_type,
            'file_url' => $this->file_path ? Storage::disk('public')->url($this->file_path) : null,
            'thumbnail_url' => $this->thumbnail_path ? Storage::disk('public')->url($this->thumbnail_path) : null,
            'year' => $this->year,
            'language' => $this->language,
            'visibility' => $this->visibility->value,
            'visibility_label' => $this->visibility->label(),
            'status' => $this->status->value,
            'status_label' => $this->status->label(),
            'view_count' => $this->view_count,
            'download_count' => $this->download_count,
            'published_at' => $this->published_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
            'user' => new UserResource($this->whenLoaded('user')),
            'category' => new CategoryResource($this->whenLoaded('category')),
            'authors' => RepositoryItemAuthorResource::collection($this->whenLoaded('authors')),
            'tags' => TagResource::collection($this->whenLoaded('tags')),
            'is_favorited' => $this->when(isset($this->is_favorited), (bool) $this->is_favorited),
        ];
    }
}
