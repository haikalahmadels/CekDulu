<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

/** `php artisan migrate:fresh --seed` must leave a demo-ready system (ERD §8.2). */
class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([ReferenceDataSeeder::class, UserSeeder::class, DemoIdentifierSeeder::class, RulesSeeder::class]);
    }
}
