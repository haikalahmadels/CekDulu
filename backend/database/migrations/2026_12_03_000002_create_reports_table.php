<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.2 reports
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reports', function (Blueprint $table) {
            $table->id();
            $table->uuid()->unique();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('identifier_id')->constrained()->cascadeOnDelete();
            $table->foreignId('modus_id')->nullable()->constrained('modus')->nullOnDelete();
            $table->text('chronology');
            $table->date('incident_date')->nullable();
            $table->boolean('evidence_consent')->default(false);
            $table->string('status', 20)->default('pending')->index();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->string('review_note', 500)->nullable();
            $table->timestamp('evidence_purge_at')->nullable()->index();
            $table->timestamps();

            $table->unique(['user_id', 'identifier_id']); // one report per account per number
            $table->index(['identifier_id', 'status', 'created_at']);
            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reports');
    }
};
