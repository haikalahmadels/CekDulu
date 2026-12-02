<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.7: counts per day only, never one row per check.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('telemetry_daily', function (Blueprint $table) {
            $table->id();
            $table->date('day');
            $table->string('scan_type', 20);
            $table->string('level', 10);
            $table->string('confidence', 10);
            $table->boolean('offline');
            $table->unsignedInteger('count')->default(0);
            $table->unique(['day', 'scan_type', 'level', 'confidence', 'offline'], 'telemetry_daily_key');
        });

        Schema::create('telemetry_modus_daily', function (Blueprint $table) {
            $table->id();
            $table->date('day');
            $table->string('modus_code', 40);
            $table->unsignedInteger('count')->default(0);
            $table->unique(['day', 'modus_code']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('telemetry_modus_daily');
        Schema::dropIfExists('telemetry_daily');
    }
};
