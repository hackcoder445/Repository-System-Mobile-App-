<?php

namespace App\Http\Controllers\Api;

use App\Enums\ItemStatus;
use App\Enums\Visibility;
use App\Http\Controllers\Controller;
use App\Http\Resources\RepositoryItemResource;
use App\Models\Download;
use App\Models\RepositoryItem;
use App\Models\RepositoryItemAuthor;
use App\Models\Tag;
use App\Services\ActivityService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class RepositoryItemController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $query = RepositoryItem::query()
            ->with(['user', 'category', 'tags', 'authors'])
            ->when($request->user(), function ($q) use ($request) {
                $q->withExists(['favorites as is_favorited' => fn ($f) => $f->where('user_id', $request->user()->id)]);
            });

        if (! $request->user()?->role?->canReview()) {
            $query->where(function ($q) use ($request) {
                $q->where('status', ItemStatus::Published)
                    ->orWhere(function ($inner) use ($request) {
                        if ($request->user()) {
                            $inner->where('user_id', $request->user()->id);
                        }
                    });
            })->where(function ($q) use ($request) {
                $q->where('visibility', Visibility::Public);
                if ($request->user()?->department_id) {
                    $q->orWhere(function ($inner) use ($request) {
                        $inner->where('visibility', Visibility::Department)
                            ->whereHas('user', fn ($u) => $u->where('department_id', $request->user()->department_id));
                    });
                }
            });
        }

        if ($search = $request->query('search')) {
            $query->where(function ($q) use ($search) {
                $q->where('title', 'ilike', "%{$search}%")
                    ->orWhere('abstract', 'ilike', "%{$search}%");
            });
        }

        $query->when($request->query('category_id'), fn ($q, $id) => $q->where('category_id', $id));
        $query->when($request->query('status'), fn ($q, $status) => $q->where('status', $status));
        $query->when($request->query('year'), fn ($q, $year) => $q->where('year', $year));
        $query->when($request->query('user_id'), fn ($q, $id) => $q->where('user_id', $id));

        $sort = $request->query('sort', 'newest');
        match ($sort) {
            'downloads' => $query->orderByDesc('download_count'),
            'views' => $query->orderByDesc('view_count'),
            'title' => $query->orderBy('title'),
            default => $query->orderByDesc('published_at')->orderByDesc('created_at'),
        };

        return RepositoryItemResource::collection(
            $query->paginate($request->integer('per_page', 15))
        );
    }

    public function featured(Request $request): AnonymousResourceCollection
    {
        $request->merge(['sort' => 'downloads']);

        return $this->index($request);
    }

    public function recent(Request $request): AnonymousResourceCollection
    {
        $request->merge(['sort' => 'newest']);

        return $this->index($request);
    }

    public function show(Request $request, RepositoryItem $item): RepositoryItemResource|JsonResponse
    {
        if (! $this->canView($request, $item)) {
            return response()->json(['message' => 'Not found.'], 404);
        }

        $item->increment('view_count');
        $item->load(['user.department', 'category', 'tags', 'authors']);

        if ($request->user()) {
            $item->setAttribute('is_favorited', $item->favorites()->where('user_id', $request->user()->id)->exists());
        }

        return new RepositoryItemResource($item);
    }

    public function store(Request $request): RepositoryItemResource
    {
        $validated = $this->validateItem($request, true);

        $item = RepositoryItem::create([
            ...$validated,
            'user_id' => $request->user()->id,
            'slug' => $this->uniqueSlug($validated['title']),
            'status' => ItemStatus::Draft,
        ]);

        $this->syncAuthorsAndTags($item, $request);
        $this->handleFileUpload($request, $item);

        ActivityService::log($request->user(), 'item.created', RepositoryItem::class, $item->id);

        return new RepositoryItemResource($item->fresh()->load(['user', 'category', 'tags', 'authors']));
    }

    public function update(Request $request, RepositoryItem $item): RepositoryItemResource|JsonResponse
    {
        if ($item->user_id !== $request->user()->id && ! $request->user()->role->isAdmin()) {
            return response()->json(['message' => 'Forbidden.'], 403);
        }

        $validated = $this->validateItem($request, false);
        if (isset($validated['title'])) {
            $validated['slug'] = $this->uniqueSlug($validated['title'], $item->id);
        }

        $item->update($validated);
        $this->syncAuthorsAndTags($item, $request);
        $this->handleFileUpload($request, $item);

        ActivityService::log($request->user(), 'item.updated', RepositoryItem::class, $item->id);

        return new RepositoryItemResource($item->fresh()->load(['user', 'category', 'tags', 'authors']));
    }

    public function destroy(Request $request, RepositoryItem $item): JsonResponse
    {
        if ($item->user_id !== $request->user()->id && ! $request->user()->role->isAdmin()) {
            return response()->json(['message' => 'Forbidden.'], 403);
        }

        if ($item->file_path) {
            Storage::disk('public')->delete($item->file_path);
        }

        $item->delete();
        ActivityService::log($request->user(), 'item.deleted', RepositoryItem::class, $item->id);

        return response()->json(['message' => 'Item deleted successfully.']);
    }

    public function submit(Request $request, RepositoryItem $item): RepositoryItemResource|JsonResponse
    {
        if ($item->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Forbidden.'], 403);
        }

        if (! $item->file_path) {
            return response()->json(['message' => 'Upload a file before submitting.'], 422);
        }

        $item->update(['status' => ItemStatus::Submitted]);
        ActivityService::notify($item->user, 'item_submitted', 'Submission received', "Your item \"{$item->title}\" has been submitted for review.");

        return new RepositoryItemResource($item->fresh()->load(['user', 'category', 'tags', 'authors']));
    }

    public function download(Request $request, RepositoryItem $item): BinaryFileResponse|JsonResponse
    {
        if (! $this->canView($request, $item)) {
            return response()->json(['message' => 'Not found.'], 404);
        }

        if (! $item->file_path || ! Storage::disk('public')->exists($item->file_path)) {
            return response()->json(['message' => 'File not available.'], 404);
        }

        $item->increment('download_count');
        Download::create([
            'user_id' => $request->user()?->id,
            'repository_item_id' => $item->id,
            'downloaded_at' => now(),
        ]);

        return response()->download(
            Storage::disk('public')->path($item->file_path),
            $item->file_name ?? basename($item->file_path)
        );
    }

    public function myItems(Request $request): AnonymousResourceCollection
    {
        $request->merge(['user_id' => $request->user()->id]);

        return $this->index($request);
    }

    public function dashboardStats(Request $request): JsonResponse
    {
        $user = $request->user();

        // Total active items in the system
        $totalItems = RepositoryItem::where('status', ItemStatus::Published)->count();

        // Total downloads
        $totalDownloads = Download::count();

        // User's own items
        $myItemsCount = RepositoryItem::where('user_id', $user->id)->count();

        // Stats by category
        $categoriesStats = \App\Models\Category::withCount(['items' => function($q) {
            $q->where('status', ItemStatus::Published);
        }])->get()->map(fn($c) => [
            'id' => $c->id,
            'name' => $c->name,
            'count' => $c->items_count,
        ]);

        // Activity over time: past 6 months of uploads
        $monthlyUploads = [];
        for ($i = 5; $i >= 0; $i--) {
            $date = now()->subMonths($i);
            $monthName = $date->format('M');
            $year = $date->year;
            $month = $date->month;

            $count = RepositoryItem::where('status', ItemStatus::Published)
                ->whereYear('created_at', $year)
                ->whereMonth('created_at', $month)
                ->count();

            $monthlyUploads[] = [
                'month' => $monthName,
                'count' => $count,
            ];
        }

        return response()->json([
            'total_items' => $totalItems,
            'total_downloads' => $totalDownloads,
            'my_items' => $myItemsCount,
            'categories' => $categoriesStats,
            'monthly_uploads' => $monthlyUploads,
        ]);
    }

    private function validateItem(Request $request, bool $creating): array
    {
        return $request->validate([
            'title' => [$creating ? 'required' : 'sometimes', 'string', 'max:255'],
            'abstract' => ['nullable', 'string'],
            'category_id' => ['nullable', 'exists:categories,id'],
            'year' => ['nullable', 'integer', 'min:1900', 'max:2100'],
            'language' => ['nullable', 'string', 'max:10'],
            'visibility' => ['nullable', Rule::enum(Visibility::class)],
            'file' => ['nullable', 'file', 'max:20480', 'mimes:pdf,doc,docx,zip,jpg,jpeg,png'],
            'authors' => ['nullable', 'array'],
            'authors.*.name' => ['required_with:authors', 'string', 'max:255'],
            'authors.*.email' => ['nullable', 'email'],
            'authors.*.is_primary' => ['nullable', 'boolean'],
            'tags' => ['nullable', 'array'],
            'tags.*' => ['string', 'max:50'],
        ]);
    }

    private function syncAuthorsAndTags(RepositoryItem $item, Request $request): void
    {
        if ($request->has('authors')) {
            $item->authors()->delete();
            foreach ($request->input('authors', []) as $author) {
                $item->authors()->create($author);
            }
        }

        if ($request->has('tags')) {
            $tagIds = collect($request->input('tags', []))->map(function (string $name) {
                $slug = Str::slug($name);

                return Tag::firstOrCreate(['slug' => $slug], ['name' => $name])->id;
            });
            $item->tags()->sync($tagIds);
        }
    }

    private function handleFileUpload(Request $request, RepositoryItem $item): void
    {
        if (! $request->hasFile('file')) {
            return;
        }

        if ($item->file_path) {
            Storage::disk('public')->delete($item->file_path);
        }

        $file = $request->file('file');
        $path = $file->store('repository-files', 'public');

        $item->update([
            'file_path' => $path,
            'file_name' => $file->getClientOriginalName(),
            'file_size' => $file->getSize(),
            'mime_type' => $file->getMimeType(),
        ]);
    }

    private function uniqueSlug(string $title, ?int $ignoreId = null): string
    {
        $base = Str::slug($title) ?: 'item';
        $slug = $base;
        $counter = 1;

        while (RepositoryItem::where('slug', $slug)->when($ignoreId, fn ($q) => $q->where('id', '!=', $ignoreId))->exists()) {
            $slug = "{$base}-{$counter}";
            $counter++;
        }

        return $slug;
    }

    private function canView(Request $request, RepositoryItem $item): bool
    {
        $user = $request->user();

        if ($user && ($user->id === $item->user_id || $user->role->canReview())) {
            return true;
        }

        if ($item->status !== ItemStatus::Published) {
            return false;
        }

        return match ($item->visibility) {
            Visibility::Public => true,
            Visibility::Department => $user && $user->department_id === $item->user?->department_id,
            Visibility::Private => false,
        };
    }
}
