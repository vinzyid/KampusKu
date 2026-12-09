<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

    'griphub' => [
        'key' => env('GRIPHUB_API_KEY'),
        'url' => env('GRIPHUB_BASE_URL', 'https://griphubrouter.web.id/v1'),
        'model' => env('GRIPHUB_MODEL', 'deepseek-v4.1-flash'),
        'fallback_model' => env('GRIPHUB_FALLBACK_MODEL', 'gemini-4-hydrogen'),
        'timeout' => env('AI_REQUEST_TIMEOUT', 80),
        'max_tokens' => env('AI_MAX_TOKENS', 2048),
    ],

    'firebase' => [
        'project_id' => env('FIREBASE_PROJECT_ID', 'kampusku-kelompok4'),
    ],

    'holiday_api' => [
        'url' => env('HOLIDAY_API_URL', 'https://dayoffapi.vercel.app/api'),
    ],

];
