<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class ApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_holidays_are_synced_and_stored(): void
    {
        Http::fake([
            'dayoffapi.vercel.app/*' => Http::response([
                ['tanggal' => '2026-01-1', 'keterangan' => 'Tahun Baru 2026 Masehi', 'is_cuti' => false],
                ['tanggal' => '2026-12-24', 'keterangan' => 'Cuti Bersama Natal', 'is_cuti' => true],
            ]),
        ]);

        $this->getJson('/api/holidays?year=2026')
            ->assertOk()
            ->assertJsonPath('year', 2026)
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.date', '2026-01-01')
            ->assertJsonPath('data.1.is_collective_leave', true);

        $this->assertDatabaseCount('holidays', 2);
    }

    public function test_stored_holidays_are_served_when_api_fails(): void
    {
        Http::fake(['dayoffapi.vercel.app/*' => Http::response([['tanggal' => '2026-08-17', 'keterangan' => 'Hari Kemerdekaan', 'is_cuti' => false]])]);
        $this->getJson('/api/holidays?year=2026')->assertOk();

        $this->travel(2)->days();
        Http::fake(['dayoffapi.vercel.app/*' => Http::response('down', 500)]);

        $this->getJson('/api/holidays?year=2026')
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }

    public function test_invalid_year_is_rejected(): void
    {
        $this->getJson('/api/holidays?year=abc')->assertUnprocessable();
    }

    public function test_assistant_requires_firebase_token(): void
    {
        $this->postJson('/api/assistant/chat', ['messages' => [['role' => 'user', 'content' => 'Halo']]])
            ->assertUnauthorized();

        $this->withToken('not-a-real-token')
            ->postJson('/api/assistant/breakdown', ['task' => ['title' => 'Laporan']])
            ->assertUnauthorized();
    }
}
