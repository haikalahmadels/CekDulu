<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// ERD §4.1 device_tokens and §4.6 Mode Pendamping.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('device_tokens', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('device_id', 64);
            $table->string('fcm_token', 512);
            $table->timestamp('last_seen_at')->nullable();
            $table->timestamps();
            $table->unique(['user_id', 'device_id']);
        });

        Schema::create('guardian_invites', function (Blueprint $table) {
            $table->id();
            $table->foreignId('inviter_id')->constrained('users')->cascadeOnDelete();
            $table->char('code_hash', 64)->index(); // SHA-256 of the 6-digit code, never the code itself
            $table->uuid('qr_token')->unique();
            $table->string('status', 20)->default('active');
            $table->foreignId('redeemed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('redeemed_at')->nullable();
            $table->timestamp('expires_at')->index();
            $table->timestamps();
        });

        Schema::create('guardian_links', function (Blueprint $table) {
            $table->id();
            $table->foreignId('protected_user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('guardian_user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('guardian_invite_id')->nullable()->constrained()->nullOnDelete();
            $table->string('status', 20)->index();
            $table->timestamp('approved_at')->nullable();
            $table->timestamp('revoked_at')->nullable();
            $table->foreignId('revoked_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->unique(['protected_user_id', 'guardian_user_id'], 'guardian_links_pair_unique');
        });
        if (DB::getDriverName() === 'mysql') {
            DB::statement('ALTER TABLE guardian_links ADD CONSTRAINT guardian_not_self CHECK (protected_user_id <> guardian_user_id)');
        }

        Schema::create('guardian_alerts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('protected_user_id')->constrained('users')->cascadeOnDelete();
            $table->uuid('client_event_id')->unique(); // idempotent outbox retries
            $table->string('scan_type', 20);
            $table->string('level', 10);
            $table->json('modus_codes');
            $table->timestamp('occurred_at');
            $table->timestamp('created_at')->nullable()->index();
        });

        Schema::create('guardian_alert_recipients', function (Blueprint $table) {
            $table->id();
            $table->foreignId('guardian_alert_id')->constrained()->cascadeOnDelete();
            $table->foreignId('guardian_user_id')->constrained('users')->cascadeOnDelete();
            $table->string('push_status', 10)->default('pending');
            $table->unsignedTinyInteger('push_attempts')->default(0);
            $table->timestamp('sent_at')->nullable();
            $table->timestamp('read_at')->nullable();
            $table->unique(['guardian_alert_id', 'guardian_user_id'], 'gar_alert_guardian_unique');
            $table->index(['guardian_user_id', 'read_at'], 'gar_guardian_read_index');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('guardian_alert_recipients');
        Schema::dropIfExists('guardian_alerts');
        Schema::dropIfExists('guardian_links');
        Schema::dropIfExists('guardian_invites');
        Schema::dropIfExists('device_tokens');
    }
};
