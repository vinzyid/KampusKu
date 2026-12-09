<?php

namespace App\Http\Controllers;

use App\Services\AssistantException;
use App\Services\StudyAssistant;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AssistantController extends Controller
{
    public function __construct(private StudyAssistant $assistant) {}

    public function chat(Request $request): JsonResponse
    {
        $data = $request->validate([
            'messages' => ['required', 'array', 'min:1', 'max:20'],
            'messages.*.role' => ['required', 'in:user,assistant'],
            'messages.*.content' => ['required', 'string', 'max:4000'],
            'context' => ['nullable', 'array'],
            'context.today' => ['nullable', 'date_format:Y-m-d'],
            'context.courses' => ['nullable', 'array', 'max:40'],
            'context.tasks' => ['nullable', 'array', 'max:60'],
        ]);

        if ($data['messages'][0]['role'] !== 'user') {
            return response()->json(['message' => 'Percakapan harus diawali pesan pengguna'], 422);
        }

        return $this->guard(fn () => [
            'reply' => $this->assistant->chat($this->uid($request), $data['messages'], $data['context'] ?? []),
        ]);
    }

    public function breakdown(Request $request): JsonResponse
    {
        $data = $request->validate([
            'task.title' => ['required', 'string', 'max:200'],
            'task.course' => ['nullable', 'string', 'max:120'],
            'task.deadline' => ['nullable', 'string', 'max:40'],
            'task.note' => ['nullable', 'string', 'max:2000'],
        ]);

        return $this->guard(fn () => [
            'steps' => $this->assistant->breakdown($this->uid($request), $data['task']),
        ]);
    }

    /** Firebase uid set by VerifyFirebaseToken. */
    private function uid(Request $request): string
    {
        return (string) $request->attributes->get('firebase_uid');
    }

    /** Turns provider failures into short messages the app can show. */
    private function guard(callable $work): JsonResponse
    {
        try {
            return response()->json($work());
        } catch (AssistantException $e) {
            return response()->json(['message' => $e->getMessage()], $e->status);
        }
    }
}
