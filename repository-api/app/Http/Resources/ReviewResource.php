<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Review */
class ReviewResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'status' => $this->status,
            'comment' => $this->comment,
            'reviewed_at' => $this->reviewed_at?->toIso8601String(),
            'reviewer' => new UserResource($this->whenLoaded('reviewer')),
            'repository_item' => new RepositoryItemResource($this->whenLoaded('repositoryItem')),
        ];
    }
}
