<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

/**
 * Local demo accounts (ERD §8.2). Password comes from DEMO_PASSWORD (default in README);
 * created_at is backdated so the demo user may report at once (24-hour rule).
 */
class UserSeeder extends Seeder
{
    public function run(): void
    {
        $password = env('DEMO_PASSWORD') ?: 'cekdulu-demo-123';
        foreach ([
            ['admin@cekdulu.test', 'Admin CekDulu', 'admin'],
            ['moderator@cekdulu.test', 'Moderator CekDulu', 'moderator'],
            ['demo@cekdulu.test', 'Nadia (demo)', 'user'],
            // Demo scenario 6: the person Nadia looks after (fictional number for the call button).
            ['sri@cekdulu.test', 'Sri Wahyuni (demo)', 'user', '+6281200000001'],
        ] as $row) {
            [$email, $name, $role] = $row;
            $phone = $row[3] ?? null;
            $user = User::firstOrNew(['email' => $email]);
            $user->forceFill([
                'name' => $name,
                'password' => $password,
                'role' => $role,
                'contact_phone_encrypted' => $phone,
                'created_at' => $user->created_at ?? now()->subDays(3),
            ])->save();
        }
    }
}
