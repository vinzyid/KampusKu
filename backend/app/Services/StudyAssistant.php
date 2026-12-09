<?php

namespace App\Services;

use App\Models\AssistantLog;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * The KampusKu study assistant. It reads the student's schedule, open tasks
 * and upcoming national holidays, then answers questions, drafts study plans,
 * or splits a task into steps. The model is served by GitHub Models
 * (OpenAI-compatible chat completions, authenticated with a GitHub token).
 */
class StudyAssistant
{
    private const SYSTEM_PROMPT = <<<'PROMPT'
Kamu adalah asisten belajar di aplikasi KampusKu, pengelola jadwal kuliah dan tugas mahasiswa.
Tugasmu membantu mahasiswa mengatur waktu: menyusun rencana belajar, memilih tugas yang dikerjakan lebih dulu,
memecah tugas besar menjadi langkah kecil, dan mengingatkan tenggat serta hari libur nasional.

Cara menjawab:
- Pakai bahasa Indonesia yang santai tetapi sopan, singkat, dan langsung ke inti.
- Dasarkan jawaban pada data jadwal, tugas, dan hari libur yang diberikan. Jangan mengarang mata kuliah, tugas, atau tanggal.
- Kalau data kurang, katakan apa yang kurang dan beri saran umum.
- Saat menyusun rencana, sebut hari dan tanggal, hindari jam kuliah yang sudah terisi, dan manfaatkan hari libur.
- Format dengan daftar pendek bila membantu. Tanpa emoji.
PROMPT;

    public function __construct(private HolidayService $holidays) {}

    /**
     * @param  list<array{role: string, content: string}>  $messages
     * @param  array<string, mixed>  $context  schedule and tasks sent by the app
     */
    public function chat(int $userId, array $messages, array $context): string
    {
        $contextBlock = $this->contextBlock($context);

        // Put the student's data ahead of the first question so the model reads it once.
        $messages[0]['content'] = $contextBlock."\n\nPertanyaan:\n".$messages[0]['content'];

        return $this->send($userId, 'chat', $messages);
    }

    /**
     * @param  array<string, mixed>  $task
     * @return list<array{title: string, minutes: int}>
     */
    public function breakdown(int $userId, array $task): array
    {
        $prompt = "Pecah tugas kuliah berikut menjadi 3 sampai 7 langkah kerja yang berurutan dan bisa dicentang.\n"
            ."Setiap langkah berisi judul singkat (maksimal 60 karakter, kalimat perintah) dan perkiraan waktu dalam menit.\n\n"
            .'Tugas: '.($task['title'] ?? '-')."\n"
            .'Mata kuliah: '.($task['course'] ?? '-')."\n"
            .'Tenggat: '.($task['deadline'] ?? '-')."\n"
            .'Catatan: '.($task['note'] ?? '-');

        $prompt .= "\n\nBalas hanya dengan JSON berbentuk {\"steps\": [{\"title\": \"...\", \"minutes\": 30}]} tanpa teks lain.";

        $raw = $this->send($userId, 'breakdown', [['role' => 'user', 'content' => $prompt]], json: true);

        $decoded = json_decode($raw, true);
        if (! is_array($decoded['steps'] ?? null)) {
            throw new AssistantException('Asisten mengirim format yang tidak dikenali, coba lagi', 502);
        }

        return array_values(array_map(fn (array $s) => [
            'title' => (string) $s['title'],
            'minutes' => max(5, (int) $s['minutes']),
        ], $decoded['steps']));
    }

    /**
     * @param  list<array{role: string, content: string}>  $messages
     */
    private function send(int $userId, string $kind, array $messages, bool $json = false): string
    {
        $config = config('services.github_models');
        if (! $config['token']) {
            throw new AssistantException('Asisten belum aktif: GITHUB_MODELS_TOKEN di server masih kosong', 503);
        }

        $log = AssistantLog::create(['user_id' => $userId, 'kind' => $kind, 'status' => 'pending']);

        $body = [
            'model' => $config['model'],
            'messages' => [['role' => 'system', 'content' => self::SYSTEM_PROMPT], ...$messages],
            'temperature' => $json ? 0.2 : 0.6,
            'max_tokens' => $json ? 800 : 1500,
        ];
        if ($json) {
            $body['response_format'] = ['type' => 'json_object'];
        }

        try {
            $response = Http::withToken($config['token'])
                ->withHeaders(['Accept' => 'application/vnd.github+json', 'X-GitHub-Api-Version' => '2022-11-28'])
                ->timeout(80)
                ->post(rtrim($config['url'], '/').'/chat/completions', $body);
        } catch (ConnectionException) {
            $log->update(['status' => 'error']);
            throw new AssistantException('Server tidak bisa menghubungi layanan AI', 504);
        }

        if ($response->failed()) {
            $log->update(['status' => 'error']);
            Log::error('GitHub Models error', ['status' => $response->status(), 'body' => $response->body()]);

            throw match (true) {
                $response->status() === 429 => new AssistantException('Kuota asisten sedang habis, coba lagi sebentar lagi', 429),
                in_array($response->status(), [401, 403], true) => new AssistantException('Token GitHub Models ditolak, periksa GITHUB_MODELS_TOKEN', 503),
                default => new AssistantException('Asisten sedang bermasalah, coba lagi nanti', 502),
            };
        }

        $choice = $response->json('choices.0');
        $text = trim((string) ($choice['message']['content'] ?? ''));

        $log->update([
            'status' => ($choice['finish_reason'] ?? '') === 'content_filter' ? 'refusal' : 'ok',
            'input_tokens' => (int) $response->json('usage.prompt_tokens', 0),
            'output_tokens' => (int) $response->json('usage.completion_tokens', 0),
        ]);

        if ($text === '' || ($choice['finish_reason'] ?? '') === 'content_filter') {
            throw new AssistantException('Asisten tidak bisa menjawab permintaan ini', 422);
        }

        return $text;
    }

    /** @param array<string, mixed> $context */
    private function contextBlock(array $context): string
    {
        $today = $context['today'] ?? now()->toDateString();
        $lines = ["Hari ini: {$today}", '', 'Jadwal kuliah mingguan:'];

        $courses = collect($context['courses'] ?? []);
        $lines = array_merge($lines, $courses->isEmpty()
            ? ['- (belum ada jadwal)']
            : $courses->map(fn ($c) => sprintf('- %s, %s %s-%s, ruang %s',
                $c['name'] ?? '-', $c['day'] ?? '-', $c['start'] ?? '-', $c['end'] ?? '-', $c['room'] ?? '-'))->all());

        $lines[] = '';
        $lines[] = 'Tugas yang belum selesai:';
        $tasks = collect($context['tasks'] ?? []);
        $lines = array_merge($lines, $tasks->isEmpty()
            ? ['- (tidak ada tugas terbuka)']
            : $tasks->map(fn ($t) => sprintf('- %s (%s), tenggat %s, prioritas %s',
                $t['title'] ?? '-', $t['course'] ?? '-', $t['deadline'] ?? '-', $t['priority'] ?? '-'))->all());

        $lines[] = '';
        $lines[] = 'Hari libur nasional 60 hari ke depan:';
        $holidays = $this->safeUpcomingHolidays();
        $lines = array_merge($lines, $holidays->isEmpty()
            ? ['- (tidak ada atau data tidak tersedia)']
            : $holidays->map(fn ($h) => sprintf('- %s: %s%s',
                $h->date->toDateString(), $h->name, $h->is_collective_leave ? ' (cuti bersama)' : ''))->all());

        return implode("\n", $lines);
    }

    private function safeUpcomingHolidays(): Collection
    {
        try {
            return $this->holidays->upcoming();
        } catch (\Throwable) {
            return collect();
        }
    }
}
