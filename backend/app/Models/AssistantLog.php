<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AssistantLog extends Model
{
    protected $fillable = ['firebase_uid', 'kind', 'model', 'input_tokens', 'output_tokens', 'status'];
}
