<?php

namespace App\Http\Controllers\Api;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\Download;
use App\Models\RepositoryItem;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class AdminController extends Controller
{
    public function stats(): JsonResponse
    {
        return response()->json([
            'users' => User::count(),
            'items' => RepositoryItem::count(),
            'published_items' => RepositoryItem::where('status', 'published')->count(),
            'downloads' => Download::count(),
            'pending_reviews' => RepositoryItem::whereIn('status', ['submitted', 'under_review'])->count(),
        ]);
    }

    public function users(): AnonymousResourceCollection
    {
        return UserResource::collection(
            User::with('department')->latest()->paginate(20)
        );
    }

    public function updateUser(Request $request, User $user): UserResource|JsonResponse
    {
        $validated = $request->validate([
            'role' => ['sometimes', Rule::enum(UserRole::class)],
            'is_active' => ['sometimes', 'boolean'],
            'department_id' => ['nullable', 'exists:departments,id'],
        ]);

        $user->update($validated);

        return new UserResource($user->fresh()->load('department'));
    }
}
