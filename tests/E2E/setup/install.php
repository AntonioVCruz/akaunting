<?php

// Run only against the disposable SQLite fixture.
require __DIR__ . '/../../../vendor/autoload.php';
$app = require __DIR__ . '/../../../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

$variables = $argv[1] ?? throw new InvalidArgumentException('Specify a private test data file.');
$database = database_path('e2e.sqlite');
$connection = config('database.default');
if (config('app.installed') || $connection !== 'sqlite' || config('database.connections.sqlite.database') !== $database || ! is_file($database) || filesize($database) !== 0) {
    throw new RuntimeException('Expected a fresh, uninstalled SQLite fixture.');
}

$credentials = ['email' => 'explorer@example.test', 'password' => bin2hex(random_bytes(20))];
$result = Illuminate\Support\Facades\Artisan::call('install', [
    '--db-name' => $database,
    '--db-username' => 'e2e',
    '--db-prefix' => 'e2e_',
    '--company-name' => 'E2E Exploration',
    '--company-email' => 'company@example.test',
    '--admin-email' => $credentials['email'],
    '--admin-password' => $credentials['password'],
    '--locale' => 'en-GB',
    '--no-interaction' => true,
]);
echo Illuminate\Support\Facades\Artisan::output();
if ($result !== 0) {
    exit($result);
}
App\Utilities\Installer::updateEnv([
    'FIREWALL_ENABLED' => 'false',
    'MODEL_CACHE_ENABLED' => 'false',
    'MAIL_MAILER' => 'log',
]);
umask(0077);
file_put_contents($variables, json_encode([
    'username' => $credentials['email'],
    'password' => $credentials['password'],
], JSON_THROW_ON_ERROR), LOCK_EX);
chmod($variables, 0600);
