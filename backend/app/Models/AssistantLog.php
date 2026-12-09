<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AssistantLog extends Model
{
    protected $fillable = ['user_id', 'kind', 'model', 'input_tokens', 'output_tokens', 'status'];
}
