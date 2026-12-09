<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CrudTest extends TestCase
{
    use RefreshDatabase;

    public function test_course_crud(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $id = $this->postJson('/api/courses', [
            'name' => 'Pemrograman Mobile', 'room' => 'Lab 3', 'day' => 3,
            'start_time' => '07:30', 'end_time' => '09:10', 'credits' => 3,
        ])->assertCreated()->json('data.id');

        $this->getJson('/api/courses')->assertOk()->assertJsonCount(1, 'data');

        $this->putJson("/api/courses/{$id}", [
            'name' => 'Pemrograman Mobile', 'room' => 'Lab 4', 'day' => 4,
            'start_time' => '10:00', 'end_time' => '11:40',
        ])->assertOk()->assertJsonPath('data.room', 'Lab 4');

        $this->deleteJson("/api/courses/{$id}")->assertNoContent();
        $this->getJson('/api/courses')->assertJsonCount(0, 'data');
    }

    public function test_course_end_time_must_follow_start(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/courses', [
            'name' => 'Basis Data', 'day' => 1, 'start_time' => '10:00', 'end_time' => '09:00',
        ])->assertUnprocessable()->assertJsonValidationErrors('end_time');
    }

    public function test_task_crud_with_course_and_steps(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $courseId = $this->postJson('/api/courses', [
            'name' => 'Basis Data', 'day' => 1, 'start_time' => '07:00', 'end_time' => '08:40',
        ])->json('data.id');

        $task = $this->postJson('/api/tasks', [
            'title' => 'Laporan ERD', 'course_id' => $courseId, 'deadline' => '2026-12-12T23:59:00+07:00',
            'priority' => 'high', 'is_done' => false,
            'steps' => [['title' => 'Gambar ERD', 'minutes' => 60, 'done' => false]],
        ])->assertCreated()
            ->assertJsonPath('data.course_name', 'Basis Data')
            ->assertJsonPath('data.steps.0.title', 'Gambar ERD')
            ->json('data');

        $this->putJson("/api/tasks/{$task['id']}", [...$task, 'is_done' => true])
            ->assertOk()->assertJsonPath('data.is_done', true);

        $this->deleteJson("/api/tasks/{$task['id']}")->assertNoContent();
    }

    public function test_students_cannot_touch_each_others_data(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);
        $id = $this->postJson('/api/courses', [
            'name' => 'Jaringan', 'day' => 2, 'start_time' => '07:00', 'end_time' => '08:40',
        ])->json('data.id');

        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/courses')->assertJsonCount(0, 'data');
        $this->deleteJson("/api/courses/{$id}")->assertNotFound();
        $this->postJson('/api/tasks', [
            'title' => 'Curang', 'course_id' => $id, 'deadline' => '2026-12-20', 'priority' => 'low', 'is_done' => false,
        ])->assertUnprocessable();
    }
}
