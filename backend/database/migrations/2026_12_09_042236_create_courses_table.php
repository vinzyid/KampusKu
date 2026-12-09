<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('courses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('name', 120);
            $table->string('lecturer', 120)->nullable();
            $table->string('room', 60)->nullable();
            $table->unsignedTinyInteger('day'); // 1 = Senin ... 7 = Minggu
            $table->string('start_time', 5);    // "07:30"
            $table->string('end_time', 5);
            $table->unsignedTinyInteger('credits')->default(2);
            $table->unsignedTinyInteger('color_index')->default(0);
            $table->timestamps();

            $table->index(['user_id', 'day']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('courses');
    }
};
