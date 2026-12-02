<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.1 users: role, activation, optional contact phone, guardian settings.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('role', 20)->default('user')->index()->after('password');
            $table->boolean('is_active')->default(true)->after('role');
            $table->text('contact_phone_encrypted')->nullable()->after('is_active');
            $table->string('guardian_alert_threshold', 10)->default('danger')->after('contact_phone_encrypted');
            $table->timestamp('guardian_paused_until')->nullable()->after('guardian_alert_threshold');
            $table->timestamp('last_login_at')->nullable()->after('guardian_paused_until');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['role', 'is_active', 'contact_phone_encrypted', 'guardian_alert_threshold', 'guardian_paused_until', 'last_login_at']);
        });
    }
};
