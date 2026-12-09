<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Accounts, schedules, and tasks moved to Firebase Authentication and
 * Cloud Firestore. Assistant logs now record the Firebase uid.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::dropIfExists('tasks');
        Schema::dropIfExists('courses');
        Schema::dropIfExists('personal_access_tokens');

        Schema::table('assistant_logs', function (Blueprint $table) {
            $table->dropConstrainedForeignId('user_id');
        });
        Schema::table('assistant_logs', function (Blueprint $table) {
            $table->string('firebase_uid', 128)->default('')->index()->after('id');
        });
    }

    public function down(): void
    {
        Schema::table('assistant_logs', function (Blueprint $table) {
            $table->dropIndex(['firebase_uid']);
            $table->dropColumn('firebase_uid');
        });
        Schema::table('assistant_logs', function (Blueprint $table) {
            $table->foreignId('user_id')->nullable()->after('id')->constrained()->cascadeOnDelete();
        });
    }
};
