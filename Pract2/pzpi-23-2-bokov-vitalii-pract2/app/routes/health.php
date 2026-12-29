<?php

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Redis;
use Illuminate\Support\Facades\Route;

// Liveness: процес PHP відповідає. Зовнішні системи не перевіряються.
Route::get('/health/live', fn () => response()->json(['status' => 'ok']));

// Readiness: чи можна спрямовувати трафік. Перевіряються PostgreSQL і Redis.
Route::get('/health/ready', function () {
    $checks = [];
    foreach ([
        'postgres' => fn () => DB::select('select 1'),
        'redis' => fn () => Redis::connection()->ping(),
    ] as $name => $probe) {
        try {
            $probe();
            $checks[$name] = 'ok';
        } catch (Throwable $e) {
            report($e);
            $checks[$name] = 'fail';
        }
    }
    $ready = ! in_array('fail', $checks, true);

    return response()->json(
        ['status' => $ready ? 'ready' : 'not ready', 'version' => getenv('APP_VERSION'), 'checks' => $checks],
        $ready ? 200 : 503,
    );
});
