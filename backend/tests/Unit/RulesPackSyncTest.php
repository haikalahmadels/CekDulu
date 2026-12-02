<?php

// The server and the app's bundled asset must ship the same rules pack.
it('keeps the backend rules pack identical to the app asset', function () {
    $backend = __DIR__.'/../../resources/rules/default_rules_pack.json';
    $app = __DIR__.'/../../../frontend/assets/rules/default_rules_pack.json';

    expect(json_decode(file_get_contents($backend), true))->toBe(json_decode(file_get_contents($app), true));
});
