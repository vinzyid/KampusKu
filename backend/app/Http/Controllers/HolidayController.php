<?php

namespace App\Http\Controllers;

use App\Models\Holiday;
use App\Services\HolidayService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class HolidayController extends Controller
{
    public function index(Request $request, HolidayService $holidays): JsonResponse
    {
        $validated = $request->validate(['year' => ['nullable', 'integer', 'between:2000,2100']]);
        $year = (int) ($validated['year'] ?? now()->year);

        $data = $holidays->forYear($year)->map(fn (Holiday $h) => [
            'date' => $h->date->toDateString(),
            'name' => $h->name,
            'is_collective_leave' => $h->is_collective_leave,
        ]);

        return response()->json(['year' => $year, 'data' => $data]);
    }
}
