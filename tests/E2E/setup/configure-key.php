<?php

// Feed the operator-provided Akaunting key over stdin, never as an argument.
require __DIR__ . '/../../../vendor/autoload.php';
$app = require __DIR__ . '/../../../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

if (! config('app.installed') || config('database.default') !== 'sqlite' || config('database.connections.sqlite.database') !== database_path('e2e.sqlite')) {
    throw new RuntimeException('Expected the disposable SQLite fixture.');
}

$key = trim(stream_get_contents(STDIN));
if ($key === '' || preg_match('/\s/', $key)) {
    fwrite(STDERR, "Expected one nonempty API key on stdin.\n");
    exit(1);
}
App\Models\Common\Company::findOrFail(1)->makeCurrent();
setting()->set('apps.api_key', $key);
setting()->save();
unset($key);
$plans = new class { use App\Traits\Plans; };
$plans->clearPlansCache();
$limits = $plans->getPlanLimits();
if (! $limits) {
    fwrite(STDERR, "Key configured locally; account plan verification failed.\n");
    exit(2);
}
foreach (['user', 'company', 'invoice'] as $type) {
    if (empty($limits->$type->action_status)) {
        fwrite(STDERR, "The Akaunting account plan does not allow the fixture to open creation forms.\n");
        exit(2);
    }
}

setting()->set('wizard.completed', 1);
setting()->save();
