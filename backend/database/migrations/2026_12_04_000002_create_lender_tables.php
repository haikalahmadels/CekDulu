<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// ERD §4.4 lender_imports, licensed_lenders
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('lender_imports', function (Blueprint $table) {
            $table->id();
            $table->string('original_filename', 191);
            $table->date('source_date');
            $table->unsignedInteger('rows_imported');
            $table->foreignId('imported_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('created_at')->nullable();
        });

        Schema::create('licensed_lenders', function (Blueprint $table) {
            $table->id();
            $table->foreignId('lender_import_id')->nullable()->constrained()->nullOnDelete();
            $table->string('name', 150);
            $table->string('normalized_name', 150)->index();
            $table->string('company_name', 191)->nullable();
            $table->string('website', 191)->nullable();
            $table->string('license_status', 30);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('licensed_lenders');
        Schema::dropIfExists('lender_imports');
    }
};
