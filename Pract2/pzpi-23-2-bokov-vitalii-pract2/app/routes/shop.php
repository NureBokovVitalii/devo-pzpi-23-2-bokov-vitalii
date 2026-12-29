<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

// Мінімальні сценарії магазину для перевірки розгортання: читання каталогу і створення замовлення.
Route::get('/catalog', fn () => response()->json([
    'version' => getenv('APP_VERSION'),
    // перелік колонок замість SELECT *: інакше ADD COLUMN під час запиту дає «cached plan must not change result type»
    'items' => DB::table('products')->orderBy('id')->limit(20)->get(['id', 'name', 'price']),
]));

Route::post('/orders', function (Request $request) {
    $id = DB::table('orders')->insertGetId([
        'customer_email' => $request->input('email', 'load@example.com'),
        'total' => 100,
        'created_at' => now(),
    ]);

    return response()->json(['id' => $id], 201);
});
