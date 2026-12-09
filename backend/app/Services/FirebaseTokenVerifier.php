<?php

namespace App\Services;

use Firebase\JWT\JWT;
use Firebase\JWT\Key;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use UnexpectedValueException;

/**
 * Verifies Firebase Authentication ID tokens sent by the Flutter app.
 * Follows https://firebase.google.com/docs/auth/admin/verify-id-tokens#verify_id_tokens_using_a_third-party_jwt_library
 */
class FirebaseTokenVerifier
{
    private const CERTS_URL = 'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com';

    /** @return string the Firebase user id (uid) */
    public function verify(string $idToken): string
    {
        $projectId = config('services.firebase.project_id');
        if (! $projectId) {
            throw new UnexpectedValueException('FIREBASE_PROJECT_ID is not set');
        }

        $keys = collect($this->publicKeys())
            ->map(fn (string $cert) => new Key($cert, 'RS256'))
            ->all();

        JWT::$leeway = 60;
        $claims = JWT::decode($idToken, $keys);

        if (($claims->aud ?? null) !== $projectId
            || ($claims->iss ?? null) !== "https://securetoken.google.com/{$projectId}"
            || empty($claims->sub)) {
            throw new UnexpectedValueException('Token was not issued for this Firebase project');
        }

        return $claims->sub;
    }

    /** @return array<string, string> key id => PEM certificate */
    private function publicKeys(): array
    {
        return Cache::remember('firebase_public_keys', now()->addHour(), function () {
            return Http::timeout(10)->get(self::CERTS_URL)->throw()->json();
        });
    }
}
