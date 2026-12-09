<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

/**
 * Nothing to seed: accounts, schedules, and tasks live in Firebase.
 * Holidays are fetched from the public API on the first request.
 */
class DatabaseSeeder extends Seeder
{
    public function run(): void {}
}
