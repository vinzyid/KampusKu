<?php

namespace App\Http\Middleware;

use App\Services\FirebaseTokenVerifier;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Lets a request through only with a valid Firebase ID token in the Authorization header. */
class VerifyFirebaseToken
{
    public function __construct(private FirebaseTokenVerifier $verifier) {}

    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();
        if (! $token) {
            return response()->json(['message' => 'Sesi login tidak ditemukan'], 401);
        }

        try {
            $uid = $this->verifier->verify($token);
        } catch (\Throwable) {
            return response()->json(['message' => 'Sesi login tidak valid, silakan masuk lagi'], 401);
        }

        $request->attributes->set('firebase_uid', $uid);

        return $next($request);
    }
}
