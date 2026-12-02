<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.2 identifiers: one row per reported/disputed number, never created by a mere check.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('identifiers', function (Blueprint $table) {
            $table->id();
            $table->string('type', 20)->index();
            $table->foreignId('financial_institution_id')->nullable()->constrained()->restrictOnDelete();
            $table->char('blind_index', 64)->unique();
            $table->text('value_encrypted');
            $table->string('value_masked', 32);
            $table->string('status', 20)->default('none')->index();
            $table->string('status_source', 10)->default('auto');
            $table->boolean('status_locked')->default(false);
            $table->unsignedInteger('reporter_count')->default(0);
            $table->unsignedInteger('report_count_total')->default(0);
            $table->foreignId('top_modus_id')->nullable()->constrained('modus')->nullOnDelete();
            $table->timestamp('last_reported_at')->nullable();
            $table->timestamp('verified_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('identifiers');
    }
};
