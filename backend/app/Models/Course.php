<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Course extends Model
{
    protected $fillable = ['name', 'lecturer', 'room', 'day', 'start_time', 'end_time', 'credits', 'color_index'];

    protected function casts(): array
    {
        return ['day' => 'integer', 'credits' => 'integer', 'color_index' => 'integer'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function toApi(): array
    {
        return [
            'id' => (string) $this->id,
            'name' => $this->name,
            'lecturer' => $this->lecturer ?? '',
            'room' => $this->room ?? '',
            'day' => $this->day,
            'start_time' => $this->start_time,
            'end_time' => $this->end_time,
            'credits' => $this->credits,
            'color_index' => $this->color_index,
        ];
    }
}
