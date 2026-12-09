<?php

namespace App\Services;

use Anthropic\Client;
use App\Models\AssistantLog;
use Illuminate\Support\Collection;
use RuntimeException;

/**
 * The KampusKu study assistant. It reads the student's schedule, open tasks
 * and upcoming national holidays, then answers questions, drafts study plans,
 * or splits a task into steps.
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

        $response = $this->send($userId, 'chat', [
            'system' => self::SYSTEM_PROMPT,
            'messages' => $messages,
            'outputConfig' => ['effort' => config('services.anthropic.effort')],
        ]);

        return $this->text($response);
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

        $response = $this->send($userId, 'breakdown', [
            'system' => self::SYSTEM_PROMPT,
            'messages' => [['role' => 'user', 'content' => $prompt]],
            'outputConfig' => [
                'effort' => 'low',
                'format' => [
                    'type' => 'json_schema',
                    'schema' => [
                        'type' => 'object',
                        'properties' => [
                            'steps' => [
                                'type' => 'array',
                                'items' => [
                                    'type' => 'object',
                                    'properties' => [
                                        'title' => ['type' => 'string'],
                                        'minutes' => ['type' => 'integer'],
                                    ],
                                    'required' => ['title', 'minutes'],
                                    'additionalProperties' => false,
                                ],
                            ],
                        ],
                        'required' => ['steps'],
                        'additionalProperties' => false,
                    ],
                ],
            ],
        ]);

        $decoded = json_decode($this->text($response), true);
        if (! is_array($decoded['steps'] ?? null)) {
            throw new RuntimeException('Assistant returned an unexpected format');
        }

        return array_values(array_map(fn (array $s) => [
            'title' => (string) $s['title'],
            'minutes' => max(5, (int) $s['minutes']),
        ], $decoded['steps']));
    }

    private function send(int $userId, string $kind, array $params): object
    {
        $client = new Client(apiKey: config('services.anthropic.key'));
        $log = AssistantLog::create(['user_id' => $userId, 'kind' => $kind, 'status' => 'pending']);

        try {
            $response = $client->beta->messages->create(
                model: config('services.anthropic.model'),
                maxTokens: 16000,
                betas: ['server-side-fallback-2026-07-01'],
                fallbacks: 'default',
                ...$params,
            );
        } catch (\Throwable $e) {
            $log->update(['status' => 'error']);
            throw $e;
        }

        $log->update([
            'status' => $response->stopReason === 'refusal' ? 'refusal' : 'ok',
            'input_tokens' => $response->usage->inputTokens ?? 0,
            'output_tokens' => $response->usage->outputTokens ?? 0,
        ]);

        if ($response->stopReason === 'refusal') {
            throw new RuntimeException('Asisten tidak bisa menjawab permintaan ini');
        }

        return $response;
    }

    private function text(object $response): string
    {
        $parts = [];
        foreach ($response->content as $block) {
            if ($block->type === 'text') {
                $parts[] = $block->text;
            }
        }

        return trim(implode("\n", $parts));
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
