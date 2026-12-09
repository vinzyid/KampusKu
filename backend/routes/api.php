<?php

use App\Http\Controllers\AssistantController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\CourseController;
use App\Http\Controllers\HolidayController;
use App\Http\Controllers\TaskController;
use Illuminate\Support\Facades\Route;

Route::get('/holidays', [HolidayController::class, 'index'])->middleware('throttle:60,1');

Route::middleware('throttle:10,1')->group(function () {
    Route::post('/auth/register', [AuthController::class, 'register']);
    Route::post('/auth/login', [AuthController::class, 'login']);
});

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::put('/auth/profile', [AuthController::class, 'updateProfile']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);

    Route::apiResource('courses', CourseController::class)->except('show');
    Route::apiResource('tasks', TaskController::class)->except('show');

    Route::middleware('throttle:20,1')->prefix('assistant')->group(function () {
        Route::post('/chat', [AssistantController::class, 'chat']);
        Route::post('/breakdown', [AssistantController::class, 'breakdown']);
    });
});
