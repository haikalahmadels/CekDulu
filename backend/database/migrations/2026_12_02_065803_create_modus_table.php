<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.4 modus
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('modus', function (Blueprint $table) {
            $table->id();
            $table->string('code', 40)->unique();
            $table->string('title', 120);
            $table->string('summary', 300);
            $table->text('characteristics')->nullable();
            $table->text('prevention')->nullable();
            $table->text('if_victim')->nullable();
            $table->text('example_message')->nullable();
            $table->string('icon', 40)->nullable();
            $table->smallInteger('sort_order')->default(0);
            $table->boolean('is_published')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('modus');
    }
};
