<?php

namespace App\Http\Controllers;

use App\Models\Course;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** CRUD for the signed-in student's weekly schedule. */
class CourseController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $courses = $request->user()->courses()->orderBy('day')->orderBy('start_time')->get();

        return response()->json(['data' => $courses->map->toApi()]);
    }

    public function store(Request $request): JsonResponse
    {
        $course = $request->user()->courses()->create($this->validated($request));

        return response()->json(['data' => $course->toApi()], 201);
    }

    public function update(Request $request, Course $course): JsonResponse
    {
        $this->authorizeOwner($request, $course);
        $course->update($this->validated($request));

        return response()->json(['data' => $course->toApi()]);
    }

    public function destroy(Request $request, Course $course): JsonResponse
    {
        $this->authorizeOwner($request, $course);
        $course->delete();

        return response()->json(null, 204);
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'lecturer' => ['nullable', 'string', 'max:120'],
            'room' => ['nullable', 'string', 'max:60'],
            'day' => ['required', 'integer', 'between:1,7'],
            'start_time' => ['required', 'date_format:H:i'],
            'end_time' => ['required', 'date_format:H:i', 'after:start_time'],
            'credits' => ['nullable', 'integer', 'between:1,6'],
            'color_index' => ['nullable', 'integer', 'between:0,20'],
        ], ['end_time.after' => 'Jam selesai harus setelah jam mulai']);
    }

    private function authorizeOwner(Request $request, Course $course): void
    {
        abort_if($course->user_id !== $request->user()->id, 404);
    }
}
