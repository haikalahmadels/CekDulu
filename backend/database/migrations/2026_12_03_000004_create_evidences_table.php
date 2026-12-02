<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.2 evidences (polymorphic: report / dispute). Files live on the private disk.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('evidences', function (Blueprint $table) {
            $table->id();
            $table->string('evidenceable_type', 50);
            $table->unsignedBigInteger('evidenceable_id');
            $table->string('disk', 20)->default('local');
            $table->string('path', 255);
            $table->string('mime', 50);
            $table->unsignedInteger('size_bytes');
            $table->char('sha256', 64);
            $table->timestamp('created_at')->nullable();

            $table->index(['evidenceable_type', 'evidenceable_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('evidences');
    }
};
