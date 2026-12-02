<?php

use App\Http\Controllers\EvidenceController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Proof images for the admin panel: staff session + signed link that expires in 5 minutes.
Route::get('/admin/evidence/{evidence}', EvidenceController::class)
    ->middleware(['auth', 'signed'])
    ->name('evidence.show');
