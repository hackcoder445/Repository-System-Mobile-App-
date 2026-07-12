<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\RepositoryItemResource;
use App\Models\Favorite;
use App\Models\RepositoryItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class FavoriteController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $items = RepositoryItem::query()
            ->whereHas('favorites', fn ($q) => $q->where('user_id', $request->user()->id))
            ->with(['user', 'category', 'tags'])
            ->latest()
            ->paginate(15);

        $items->getCollection()->transform(fn ($item) => tap($item, fn ($i) => $i->setAttribute('is_favorited', true)));

        return RepositoryItemResource::collection($items);
    }

    public function store(Request $request, RepositoryItem $item): JsonResponse
    {
        Favorite::firstOrCreate([
            'user_id' => $request->user()->id,
            'repository_item_id' => $item->id,
        ]);

        return response()->json(['message' => 'Added to favorites.']);
    }

    public function destroy(Request $request, RepositoryItem $item): JsonResponse
    {
        Favorite::where('user_id', $request->user()->id)
            ->where('repository_item_id', $item->id)
            ->delete();

        return response()->json(['message' => 'Removed from favorites.']);
    }
}
