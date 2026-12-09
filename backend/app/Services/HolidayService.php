<?php

namespace App\Services;

use App\Models\Holiday;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Pulls Indonesian national holidays from a public API and keeps a copy in
 * PostgreSQL, so the assistant and the app still have data when the API is down.
 */
class HolidayService
{
    /** Holidays for a year, synced from the API when the stored copy is missing or stale. */
    public function forYear(int $year): Collection
    {
        $stored = Holiday::where('year', $year)->orderBy('date')->get();
        $isStale = $stored->isEmpty()
            || $stored->max('updated_at')?->lt(now()->subDay());

        if ($isStale) {
            try {
                $this->sync($year);
                $stored = Holiday::where('year', $year)->orderBy('date')->get();
            } catch (\Throwable $e) {
                Log::warning('Holiday sync failed, serving stored copy', ['year' => $year, 'error' => $e->getMessage()]);
            }
        }

        return $stored;
    }

    /** Holidays between today and the given number of days ahead. */
    public function upcoming(int $days = 60): Collection
    {
        $today = CarbonImmutable::today();
        $until = $today->addDays($days);

        $years = array_unique([$today->year, $until->year]);
        $all = collect($years)->flatMap(fn (int $year) => $this->forYear($year));

        return $all
            ->filter(fn (Holiday $h) => $h->date->betweenIncluded($today, $until))
            ->values();
    }

    public function sync(int $year): void
    {
        $response = Http::timeout(10)
            ->acceptJson()
            ->get(config('services.holiday_api.url'), ['year' => $year])
            ->throw();

        foreach ($response->json() as $row) {
            $date = $this->parseDate($row['tanggal'] ?? null);
            if ($date === null || $date->year !== $year) {
                continue;
            }

            Holiday::updateOrCreate(
                ['date' => $date->toDateString(), 'name' => trim($row['keterangan'] ?? 'Hari libur')],
                ['is_collective_leave' => (bool) ($row['is_cuti'] ?? false), 'year' => $year],
            )->touch();
        }
    }

    /** The API sometimes returns unpadded dates such as 2026-01-1. */
    private function parseDate(?string $raw): ?CarbonImmutable
    {
        if (! $raw || ! preg_match('/^(\d{4})-(\d{1,2})-(\d{1,2})$/', $raw, $m)) {
            return null;
        }

        return CarbonImmutable::createFromDate((int) $m[1], (int) $m[2], (int) $m[3])->startOfDay();
    }
}
