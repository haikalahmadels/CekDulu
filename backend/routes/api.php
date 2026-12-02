<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\DeviceController;
use App\Http\Controllers\Api\V1\DisputeController;
use App\Http\Controllers\Api\V1\GuardianController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\RulesController;
use App\Http\Controllers\Api\V1\SignalsController;
use App\Http\Controllers\Api\V1\TelemetryController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', HealthController::class);
    Route::middleware('throttle:rules')->group(function () {
        Route::get('/rules/version', [RulesController::class, 'version']);
        Route::get('/rules/pack', [RulesController::class, 'pack']);
    });
    Route::post('/signals/batch', [SignalsController::class, 'batch'])->middleware('throttle:signals');
    Route::post('/telemetry/events', [TelemetryController::class, 'store'])->middleware('throttle:telemetry');

    Route::middleware('throttle:auth')->group(function () {
        Route::post('/auth/register', [AuthController::class, 'register']);
        Route::post('/auth/login', [AuthController::class, 'login']);
        Route::post('/auth/forgot-password', [AuthController::class, 'forgot']);
        Route::post('/auth/reset-password', [AuthController::class, 'reset']);
    });

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::patch('/auth/me', [AuthController::class, 'update']);
        Route::put('/auth/password', [AuthController::class, 'password']);
        Route::delete('/auth/me', [AuthController::class, 'destroy']);

        Route::post('/reports', [ReportController::class, 'store']);
        Route::get('/reports/mine', [ReportController::class, 'mine']);
        Route::get('/reports/{uuid}', [ReportController::class, 'show']);
        Route::delete('/reports/{uuid}', [ReportController::class, 'destroy']);

        Route::post('/disputes', [DisputeController::class, 'store'])->middleware('throttle:disputes');
        Route::get('/disputes/mine', [DisputeController::class, 'mine']);
        Route::get('/disputes/{uuid}', [DisputeController::class, 'show']);

        Route::put('/devices/fcm-token', [DeviceController::class, 'token']);
        Route::delete('/devices/{deviceId}', [DeviceController::class, 'destroy']);

        Route::prefix('guardian')->group(function () {
            Route::get('/overview', [GuardianController::class, 'overview']);
            Route::patch('/settings', [GuardianController::class, 'settings']);
            Route::post('/invites', [GuardianController::class, 'createInvite'])->middleware('throttle:guardian-invite');
            Route::post('/invites/redeem', [GuardianController::class, 'redeem'])->middleware('throttle:guardian-redeem');
            Route::delete('/invites/{id}', [GuardianController::class, 'cancelInvite'])->whereNumber('id');
            Route::post('/links/{id}/approve', [GuardianController::class, 'approve'])->whereNumber('id');
            Route::post('/links/{id}/decline', [GuardianController::class, 'decline'])->whereNumber('id');
            Route::delete('/links/{id}', [GuardianController::class, 'revoke'])->whereNumber('id');
            Route::post('/alerts', [GuardianController::class, 'storeAlert'])->middleware('throttle:guardian-alert');
            Route::get('/alerts', [GuardianController::class, 'alerts']);
            Route::post('/alerts/{id}/read', [GuardianController::class, 'readAlert'])->whereNumber('id');
        });
    });
});
