<?php

namespace App\Http\Controllers;

use Anthropic\Core\Exceptions\APIConnectionException;
use Anthropic\Core\Exceptions\APIStatusException;
use Anthropic\Core\Exceptions\AuthenticationException;
use Anthropic\Core\Exceptions\RateLimitException;
use App\Services\StudyAssistant;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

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

    private function uid(Request $request): string
    {
        return (string) $request->attributes->get('firebase_uid');
    }

    /** Turns provider failures into short messages the app can show. */
    private function guard(callable $work): JsonResponse
    {
        try {
            return response()->json($work());
        } catch (RateLimitException) {
            return response()->json(['message' => 'Asisten sedang sibuk, coba lagi sebentar lagi'], 429);
        } catch (AuthenticationException $e) {
            Log::error('Anthropic key rejected', ['error' => $e->getMessage()]);

            return response()->json(['message' => 'Asisten belum dikonfigurasi di server'], 503);
        } catch (APIStatusException $e) {
            Log::error('Anthropic API error', ['error' => $e->getMessage()]);

            return response()->json(['message' => 'Asisten sedang bermasalah, coba lagi nanti'], 502);
        } catch (APIConnectionException) {
            return response()->json(['message' => 'Server tidak bisa menghubungi layanan AI'], 504);
        } catch (\RuntimeException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }
}
