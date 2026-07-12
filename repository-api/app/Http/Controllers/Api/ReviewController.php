<?php

namespace App\Http\Controllers\Api;

use App\Enums\ItemStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\RepositoryItemResource;
use App\Http\Resources\ReviewResource;
use App\Models\RepositoryItem;
use App\Models\Review;
use App\Services\ActivityService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class ReviewController extends Controller
{
    public function pending(): AnonymousResourceCollection
    {
        $reviews = RepositoryItem::query()
            ->whereIn('status', [ItemStatus::Submitted, ItemStatus::UnderReview])
            ->with(['user', 'category'])
            ->latest()
            ->paginate(15);

        return RepositoryItemResource::collection($reviews);
    }

    public function store(Request $request, RepositoryItem $item): ReviewResource|JsonResponse
    {
        $validated = $request->validate([
            'status' => ['required', Rule::in(['approved', 'rejected', 'revision'])],
            'comment' => ['nullable', 'string', 'max:2000'],
        ]);

        $newStatus = match ($validated['status']) {
            'approved' => ItemStatus::Published,
            'rejected' => ItemStatus::Rejected,
            default => ItemStatus::UnderReview,
        };

        $review = Review::create([
            'repository_item_id' => $item->id,
            'reviewer_id' => $request->user()->id,
            'status' => $validated['status'],
            'comment' => $validated['comment'] ?? null,
            'reviewed_at' => now(),
        ]);

        $item->update([
            'status' => $newStatus,
            'published_at' => $validated['status'] === 'approved' ? now() : null,
        ]);

        ActivityService::notify(
            $item->user,
            'item_reviewed',
            'Review update',
            "Your item \"{$item->title}\" was {$validated['status']}."
        );

        ActivityService::log($request->user(), 'item.reviewed', Review::class, $review->id);

        return new ReviewResource($review->load(['reviewer', 'repositoryItem']));
    }
}
