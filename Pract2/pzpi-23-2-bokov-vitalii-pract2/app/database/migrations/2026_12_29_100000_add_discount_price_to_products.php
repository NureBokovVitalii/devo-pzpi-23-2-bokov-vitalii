<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

// Expand: нова колонка без значення за замовчуванням. PostgreSQL змінює лише каталог,
// рядки не переписуються; блокування коротке і обмежене lock_timeout.
return new class extends Migration
{
    public function up(): void
    {
        DB::statement('ALTER TABLE products ADD COLUMN IF NOT EXISTS discount_price numeric(10,2) NULL');
    }

    // Видалення колонки (Contract) виконується окремим релізом, а не під час відкату.
    public function down(): void {}
};
