<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

// Expand: індекс будується без блокування записів у таблицю orders.
return new class extends Migration
{
    // CREATE INDEX CONCURRENTLY не можна виконувати всередині транзакції.
    public $withinTransaction = false;

    public function up(): void
    {
        // Після перерваної побудови лишається недійсний індекс, тому його спершу прибирають.
        $invalid = DB::selectOne("SELECT 1 AS found FROM pg_index i JOIN pg_class c ON c.oid = i.indexrelid
            WHERE c.relname = 'orders_customer_email_idx' AND NOT i.indisvalid");
        if ($invalid) {
            DB::statement('DROP INDEX CONCURRENTLY orders_customer_email_idx');
        }
        DB::statement('CREATE INDEX CONCURRENTLY IF NOT EXISTS orders_customer_email_idx ON orders (customer_email)');
    }

    public function down(): void {}
};
