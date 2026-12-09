<?php

use App\Http\Controllers\AssistantController;
use App\Http\Controllers\HolidayController;
use App\Http\Middleware\VerifyFirebaseToken;
use Illuminate\Support\Facades\Route;

Route::get('/holidays', [HolidayController::class, 'index'])->middleware('throttle:60,1');

// Login, jadwal, dan tugas ada di Firebase. Server ini hanya memegang kunci
// asisten AI, dan menerima permintaan yang membawa ID token Firebase yang sah.
Route::middleware([VerifyFirebaseToken::class, 'throttle:20,1'])->prefix('assistant')->group(function () {
    Route::post('/chat', [AssistantController::class, 'chat']);
    Route::post('/breakdown', [AssistantController::class, 'breakdown']);
});
