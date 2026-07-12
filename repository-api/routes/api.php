<?php

use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\DepartmentController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\RepositoryItemController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\TagController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/departments', [DepartmentController::class, 'index']);
    Route::get('/categories', [CategoryController::class, 'index']);
    Route::get('/tags', [TagController::class, 'index']);

    Route::get('/items', [RepositoryItemController::class, 'index']);
    Route::get('/items/featured', [RepositoryItemController::class, 'featured']);
    Route::get('/items/recent', [RepositoryItemController::class, 'recent']);
    Route::get('/items/{item}', [RepositoryItemController::class, 'show']);
    Route::get('/items/{item}/download', [RepositoryItemController::class, 'download']);

    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login']);
    Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::get('/me', [AuthController::class, 'me']);
        Route::put('/profile', [AuthController::class, 'updateProfile']);
        Route::put('/change-password', [AuthController::class, 'changePassword']);

        Route::get('/my-items', [RepositoryItemController::class, 'myItems']);
        Route::get('/stats', [RepositoryItemController::class, 'dashboardStats']);
        Route::post('/items', [RepositoryItemController::class, 'store']);
        Route::post('/items/{item}', [RepositoryItemController::class, 'update']);
        Route::delete('/items/{item}', [RepositoryItemController::class, 'destroy']);
        Route::post('/items/{item}/submit', [RepositoryItemController::class, 'submit']);

        Route::get('/favorites', [FavoriteController::class, 'index']);
        Route::post('/favorites/{item}', [FavoriteController::class, 'store']);
        Route::delete('/favorites/{item}', [FavoriteController::class, 'destroy']);

        Route::get('/notifications', [NotificationController::class, 'index']);
        Route::get('/notifications/unread-count', [NotificationController::class, 'unreadCount']);
        Route::post('/notifications/{notification}/read', [NotificationController::class, 'markAsRead']);
        Route::post('/notifications/read-all', [NotificationController::class, 'markAllAsRead']);

        Route::middleware('role:lecturer,admin')->group(function () {
            Route::get('/reviews/pending', [ReviewController::class, 'pending']);
            Route::post('/reviews/{item}', [ReviewController::class, 'store']);
        });

        Route::middleware('role:admin')->prefix('admin')->group(function () {
            Route::get('/stats', [AdminController::class, 'stats']);
            Route::get('/users', [AdminController::class, 'users']);
            Route::put('/users/{user}', [AdminController::class, 'updateUser']);
        });
    });
});
