<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.2 financial_institutions
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('financial_institutions', function (Blueprint $table) {
            $table->id();
            $table->string('code', 10)->unique();
            $table->string('name', 100);
            $table->string('short_name', 30);
            $table->string('type', 10)->index();
            $table->unsignedTinyInteger('account_length_min')->nullable();
            $table->unsignedTinyInteger('account_length_max')->nullable();
            $table->json('ocr_keywords')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('financial_institutions');
    }
};
