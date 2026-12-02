<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.3 risk_signals, signal_modus, rules_versions. Text patterns, keyword lists,
// thresholds and brands stay in the base pack file for now (not admin-editable yet).
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('risk_signals', function (Blueprint $table) {
            $table->id();
            $table->string('code', 50)->unique();
            $table->string('category', 20)->index();
            $table->string('title', 120);
            $table->string('explanation', 500);
            $table->string('technical_note', 500)->nullable();
            $table->decimal('weight', 4, 3);
            $table->boolean('is_override')->default(false);
            $table->boolean('is_active')->default(true);
            $table->json('condition')->nullable(); // combos: {"all_of": [["A","B"],["C"]]}
            $table->smallInteger('sort_order')->default(0);
            $table->timestamps();
        });

        Schema::create('signal_modus', function (Blueprint $table) {
            $table->foreignId('risk_signal_id')->constrained()->cascadeOnDelete();
            $table->foreignId('modus_id')->constrained('modus')->cascadeOnDelete();
            $table->primary(['risk_signal_id', 'modus_id']);
        });

        Schema::create('rules_versions', function (Blueprint $table) {
            $table->id();
            $table->string('version', 30)->unique();
            $table->char('checksum', 64);
            $table->longText('pack_json');
            $table->foreignId('triggered_by')->nullable()->constrained('users')->nullOnDelete();
            $table->string('change_summary', 255)->nullable();
            $table->timestamp('created_at')->nullable()->index();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('rules_versions');
        Schema::dropIfExists('signal_modus');
        Schema::dropIfExists('risk_signals');
    }
};
