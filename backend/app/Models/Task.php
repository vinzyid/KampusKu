<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Task extends Model
{
    protected $fillable = ['course_id', 'title', 'deadline', 'priority', 'is_done', 'note', 'steps'];

    protected function casts(): array
    {
        return [
            'deadline' => 'datetime',
            'is_done' => 'boolean',
            'steps' => 'array',
        ];
    }

    public function course(): BelongsTo
    {
        return $this->belongsTo(Course::class);
    }

    public function toApi(): array
    {
        return [
            'id' => (string) $this->id,
            'course_id' => $this->course_id ? (string) $this->course_id : null,
            'course_name' => $this->course?->name ?? '',
            'title' => $this->title,
            'deadline' => $this->deadline->toIso8601String(),
            'priority' => $this->priority,
            'is_done' => $this->is_done,
            'note' => $this->note ?? '',
            'steps' => $this->steps ?? [],
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
