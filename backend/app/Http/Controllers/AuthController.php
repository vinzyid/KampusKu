<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\ValidationException;

/** Registration, login and logout with Sanctum personal access tokens. */
class AuthController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'email' => ['required', 'email', 'max:190', 'unique:users,email'],
            'password' => ['required', 'string', Password::min(6)],
            'nim' => ['required', 'regex:/^\d{6,15}$/'],
            'study_program' => ['required', 'string', 'max:120'],
        ], [
            'email.unique' => 'Email ini sudah terdaftar. Coba masuk.',
            'nim.regex' => 'NIM berisi 6 sampai 15 angka',
        ]);

        $user = User::create([...$data, 'email' => strtolower($data['email'])]);

        return response()->json($this->session($user, $request), 201);
    }

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::where('email', strtolower($data['email']))->first();
        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['email' => 'Email atau kata sandi salah']);
        }

        return response()->json($this->session($user, $request));
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => 'Berhasil keluar']);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json(['user' => $request->user()->toProfile()]);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'nim' => ['required', 'regex:/^\d{6,15}$/'],
            'study_program' => ['nullable', 'string', 'max:120'],
            'semester' => ['required', 'integer', 'between:1,14'],
        ]);

        $request->user()->update($data);

        return response()->json(['user' => $request->user()->fresh()->toProfile()]);
    }

    private function session(User $user, Request $request): array
    {
        $device = substr($request->userAgent() ?? 'app', 0, 60);

        return [
            'token' => $user->createToken($device)->plainTextToken,
            'user' => $user->toProfile(),
        ];
    }
}
