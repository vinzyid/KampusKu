<?php

namespace App\Http\Controllers;

use App\Models\Task;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** CRUD for the signed-in student's assignments. */
class TaskController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $tasks = $request->user()->tasks()->with('course')->orderBy('deadline')->get();

        return response()->json(['data' => $tasks->map->toApi()]);
    }

    public function store(Request $request): JsonResponse
    {
        $task = $request->user()->tasks()->create($this->validated($request));

        return response()->json(['data' => $task->load('course')->toApi()], 201);
    }

    public function update(Request $request, Task $task): JsonResponse
    {
        $this->authorizeOwner($request, $task);
        $task->update($this->validated($request));

        return response()->json(['data' => $task->load('course')->toApi()]);
    }

    public function destroy(Request $request, Task $task): JsonResponse
    {
        $this->authorizeOwner($request, $task);
        $task->delete();

        return response()->json(null, 204);
    }

    private function validated(Request $request): array
    {
        $userId = $request->user()->id;

        return $request->validate([
            'title' => ['required', 'string', 'max:200'],
            'course_id' => ['nullable', Rule::exists('courses', 'id')->where('user_id', $userId)],
            'deadline' => ['required', 'date'],
            'priority' => ['required', Rule::in(['low', 'medium', 'high'])],
            'is_done' => ['required', 'boolean'],
            'note' => ['nullable', 'string', 'max:2000'],
            'steps' => ['nullable', 'array', 'max:12'],
            'steps.*.title' => ['required', 'string', 'max:120'],
            'steps.*.minutes' => ['nullable', 'integer', 'between:0,1440'],
            'steps.*.done' => ['nullable', 'boolean'],
        ]);
    }

    private function authorizeOwner(Request $request, Task $task): void
    {
        abort_if($task->user_id !== $request->user()->id, 404);
    }
}
