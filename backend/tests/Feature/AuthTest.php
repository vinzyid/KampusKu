<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    private array $student = [
        'name' => 'Rafi Pandya',
        'email' => 'rafi@kampus.test',
        'password' => 'rahasia123',
        'nim' => '2341720001',
        'study_program' => 'Teknik Informatika',
    ];

    public function test_student_can_register_and_receives_token(): void
    {
        $this->postJson('/api/auth/register', $this->student)
            ->assertCreated()
            ->assertJsonStructure(['token', 'user' => ['id', 'name', 'email', 'nim', 'study_program', 'semester']])
            ->assertJsonPath('user.nim', '2341720001');
    }

    public function test_duplicate_email_is_rejected(): void
    {
        $this->postJson('/api/auth/register', $this->student)->assertCreated();
        $this->postJson('/api/auth/register', $this->student)
            ->assertUnprocessable()
            ->assertJsonValidationErrors('email');
    }

    public function test_login_with_wrong_password_fails(): void
    {
        $this->postJson('/api/auth/register', $this->student);
        $this->postJson('/api/auth/login', ['email' => $this->student['email'], 'password' => 'salah'])
            ->assertUnprocessable();
    }

    public function test_login_me_update_and_logout(): void
    {
        $this->postJson('/api/auth/register', $this->student);
        $token = $this->postJson('/api/auth/login', [
            'email' => 'RAFI@kampus.test',
            'password' => 'rahasia123',
        ])->assertOk()->json('token');

        $this->withToken($token)->getJson('/api/auth/me')->assertJsonPath('user.name', 'Rafi Pandya');

        $this->withToken($token)->putJson('/api/auth/profile', [
            'name' => 'Rafi P. Prabowo', 'nim' => '2341720001', 'study_program' => 'TI', 'semester' => 5,
        ])->assertOk()->assertJsonPath('user.semester', 5);

        $this->withToken($token)->postJson('/api/auth/logout')->assertOk();
        // The register token remains; only the login token is revoked.
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    public function test_protected_routes_need_a_token(): void
    {
        $this->getJson('/api/courses')->assertUnauthorized();
        $this->getJson('/api/tasks')->assertUnauthorized();
        $this->assertSame(0, User::count());
    }
}
