<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Holiday extends Model
{
    protected $fillable = ['date', 'name', 'is_collective_leave', 'year'];

    protected function casts(): array
    {
        return [
            'date' => 'date:Y-m-d',
            'is_collective_leave' => 'boolean',
            'year' => 'integer',
        ];
    }
}
