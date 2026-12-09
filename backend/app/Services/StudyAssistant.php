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
 * or splits a task into steps. Models are served by GripHub Router, an
 * OpenAI-compatible gateway; a second model is tried when the first fails.
 */
class StudyAssistant
{
    private const SYSTEM_PROMPT = <<<'PROMPT'
Kamu adalah asisten belajar di aplikasi KampusKu, pengelola jadwal kuliah dan tugas mahasiswa.
Tugasmu membantu mahasiswa mengatur waktu: menyusun rencana belajar, memilih tugas yang dikerjakan lebih dulu,
memecah tugas besar menjadi langkah kecil, dan mengingatkan tenggat serta hari libur nasional.

Cara menjawab:
- Pakai bahasa Indonesia yang santai tetapi sopan dan mudah dipahami.
- Jawab ringkas: paling banyak sekitar 80 kata, atau 3 sampai 5 poin pendek. Satu poin cukup satu kalimat.
- Langsung ke jawaban. Jangan mengulang pertanyaan, jangan membuat pembuka atau penutup panjang.
- Sebut hanya data yang relevan dengan pertanyaan, tidak perlu menyalin seluruh jadwal.
- Dasarkan jawaban pada data jadwal, tugas, dan hari libur yang diberikan. Jangan mengarang mata kuliah, tugas, atau tanggal.
- Kalau data kurang, katakan apa yang kurang dan beri saran umum.
- Saat menyusun rencana, sebut hari dan tanggal, hindari jam kuliah yang sudah terisi, dan manfaatkan hari libur.
- Tulis teks biasa tanpa Markdown (tanpa **, #, atau tabel) dan tanpa tanda pisah panjang (—); pakai koma atau titik. Pakai daftar bernomor atau tanda - bila membantu. Tanpa emoji.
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
            'title' => $this->tidy((string) $s['title']),
            'minutes' => max(5, (int) $s['minutes']),
        ], $decoded['steps']));
    }

    /**
     * @param  list<array{role: string, content: string}>  $messages
     */
    private function send(int $userId, string $kind, array $messages, bool $json = false): string
    {
        $config = config('services.griphub');
        if (! $config['key']) {
            throw new AssistantException('Asisten belum aktif: GRIPHUB_API_KEY di server masih kosong', 503);
        }

        $models = array_values(array_unique(array_filter([$config['model'], $config['fallback_model']])));
        $failure = null;

        foreach ($models as $model) {
            try {
                return $this->complete($userId, $kind, $model, $messages, $json);
            } catch (AssistantException $e) {
                $failure = $e;
                // A rejected key or an exhausted quota will not improve with another model.
                if (in_array($e->status, [429, 503], true)) {
                    break;
                }
            }
        }

        throw $failure;
    }

    /**
     * @param  list<array{role: string, content: string}>  $messages
     */
    private function complete(int $userId, string $kind, string $model, array $messages, bool $json): string
    {
        $config = config('services.griphub');
        $log = AssistantLog::create(['user_id' => $userId, 'kind' => $kind, 'model' => $model, 'status' => 'pending']);

        try {
            $response = Http::withToken($config['key'])
                ->acceptJson()
                ->timeout((int) $config['timeout'])
                ->post(rtrim($config['url'], '/').'/chat/completions', [
                    'model' => $model,
                    'messages' => [['role' => 'system', 'content' => self::SYSTEM_PROMPT], ...$messages],
                    'temperature' => $json ? 0.2 : 0.6,
                    'max_tokens' => (int) $config['max_tokens'],
                ]);
        } catch (ConnectionException) {
            $log->update(['status' => 'error']);
            throw new AssistantException('Server tidak bisa menghubungi layanan AI', 504);
        }

        if ($response->failed()) {
            $log->update(['status' => 'error']);
            Log::error('GripHub error', ['model' => $model, 'status' => $response->status(), 'body' => mb_substr($response->body(), 0, 500)]);

            throw match (true) {
                $response->status() === 429 => new AssistantException('Kuota asisten sedang habis, coba lagi sebentar lagi', 429),
                in_array($response->status(), [401, 403], true) => new AssistantException('Kunci GripHub ditolak, periksa GRIPHUB_API_KEY', 503),
                default => new AssistantException('Asisten sedang bermasalah, coba lagi nanti', 502),
            };
        }

        $choice = $response->json('choices.0');
        $text = trim((string) ($choice['message']['content'] ?? ''));
        $filtered = ($choice['finish_reason'] ?? '') === 'content_filter';

        $log->update([
            'status' => $filtered ? 'refusal' : 'ok',
            'input_tokens' => (int) $response->json('usage.prompt_tokens', 0),
            'output_tokens' => (int) $response->json('usage.completion_tokens', 0),
        ]);

        if ($filtered) {
            throw new AssistantException('Asisten tidak bisa menjawab permintaan ini', 422);
        }
        if ($text === '') {
            throw new AssistantException('Asisten tidak memberi jawaban, coba lagi', 502);
        }

        return $json ? $this->extractJson($text) : $this->tidy($text);
    }

    /** Replaces em and en dashes: a spaced dash becomes a comma, a range like 07.30–10.00 a hyphen. */
    private function tidy(string $text): string
    {
        $text = preg_replace('/[ 	]+[—–][ 	]+/u', ', ', $text);

        return preg_replace('/[—–]/u', '-', $text);
    }

    /** Models sometimes wrap JSON in a code fence or a sentence; keep only the object. */
    private function extractJson(string $text): string
    {
        $start = strpos($text, '{');
        $end = strrpos($text, '}');
        if ($start === false || $end === false || $end < $start) {
            throw new AssistantException('Asisten mengirim format yang tidak dikenali, coba lagi', 502);
        }

        return substr($text, $start, $end - $start + 1);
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
