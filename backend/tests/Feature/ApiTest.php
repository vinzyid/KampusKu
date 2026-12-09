<?php

namespace Tests\Feature;

use App\Services\FirebaseTokenVerifier;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class ApiTest extends TestCase
{
    use RefreshDatabase;

    /** Accepts the token "valid-token" as the given Firebase user. */
    private function signedInAs(string $uid): void
    {
        $this->mock(FirebaseTokenVerifier::class)
            ->shouldReceive('verify')->with('valid-token')->andReturn($uid);
        $this->withToken('valid-token');
    }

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

    public function test_assistant_reports_missing_token(): void
    {
        config(['services.griphub.key' => null]);
        $this->signedInAs('uid-demo');

        $this->postJson('/api/assistant/chat', ['messages' => [['role' => 'user', 'content' => 'Halo']]])
            ->assertStatus(503)
            ->assertJsonPath('message', 'Asisten belum aktif: GRIPHUB_API_KEY di server masih kosong');
    }

    public function test_assistant_chat_uses_griphub(): void
    {
        config(['services.griphub.key' => 'test-key']);
        Http::fake([
            'dayoffapi.vercel.app/*' => Http::response([]),
            'griphubrouter.web.id/*' => Http::response([
                'choices' => [['message' => ['role' => 'assistant', 'content' => 'Kerjakan laporan dulu — sebelum kuliah 07.30–10.00.'], 'finish_reason' => 'stop']],
                'usage' => ['prompt_tokens' => 120, 'completion_tokens' => 8],
            ]),
        ]);
        $this->signedInAs('uid-demo');

        $this->postJson('/api/assistant/chat', ['messages' => [['role' => 'user', 'content' => 'Mulai dari mana?']]])
            ->assertOk()
            ->assertJsonPath('reply', 'Kerjakan laporan dulu, sebelum kuliah 07.30-10.00.');

        Http::assertSent(fn ($request) => $request->url() === 'https://griphubrouter.web.id/v1/chat/completions'
            && $request['model'] === 'deepseek-v4.1-flash'
            && $request->hasHeader('Authorization', 'Bearer test-key')
            && $request['messages'][0]['role'] === 'system');
        $this->assertDatabaseHas('assistant_logs', ['firebase_uid' => 'uid-demo', 'status' => 'ok', 'model' => 'deepseek-v4.1-flash', 'input_tokens' => 120]);
    }

    public function test_assistant_breakdown_parses_steps(): void
    {
        config(['services.griphub.key' => 'test-key']);
        Http::fake(['griphubrouter.web.id/*' => Http::response([
            'choices' => [['message' => ['content' => "Berikut langkahnya:
```json
{\"steps\":[{\"title\":\"Baca soal\",\"minutes\":2},{\"title\":\"Tulis draf\",\"minutes\":60}]}
```"], 'finish_reason' => 'stop']],
        ])]);
        $this->signedInAs('uid-demo');

        $this->postJson('/api/assistant/breakdown', ['task' => ['title' => 'Laporan praktikum']])
            ->assertOk()
            ->assertJsonCount(2, 'steps')
            ->assertJsonPath('steps.0.minutes', 5)
            ->assertJsonPath('steps.1.title', 'Tulis draf');
    }

    public function test_assistant_maps_rate_limit(): void
    {
        config(['services.griphub.key' => 'test-key']);
        Http::fake(['griphubrouter.web.id/*' => Http::response(['error' => 'rate limited'], 429)]);
        $this->signedInAs('uid-demo');

        $this->postJson('/api/assistant/chat', ['messages' => [['role' => 'user', 'content' => 'Halo']]])
            ->assertStatus(429);
    }

    public function test_assistant_falls_back_to_second_model(): void
    {
        config(['services.griphub.key' => 'test-key']);
        Http::fake([
            'dayoffapi.vercel.app/*' => Http::response([]),
            'griphubrouter.web.id/*' => Http::sequence()
                ->push(['error' => 'upstream down'], 500)
                ->push(['choices' => [['message' => ['content' => 'Jawaban cadangan'], 'finish_reason' => 'stop']]]),
        ]);
        $this->signedInAs('uid-demo');

        $this->postJson('/api/assistant/chat', ['messages' => [['role' => 'user', 'content' => 'Halo']]])
            ->assertOk()
            ->assertJsonPath('reply', 'Jawaban cadangan');

        Http::assertSent(fn ($request) => str_contains($request->url(), 'griphub') && $request['model'] === 'gemini-4-hydrogen');
    }
}
