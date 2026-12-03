<?php

use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

it('reports the API is up', function () {
    config(['cekdulu.fake_externals' => true]);

    $this->getJson('/api/v1/health')
        ->assertOk()
        ->assertJsonPath('data.status', 'ok')
        ->assertJsonPath('data.fake_externals', true)
        ->assertJsonStructure(['data' => ['status', 'time', 'rules_version', 'fake_externals']]);
});

it('reports the published rules version', function () {
    $v = app(App\Services\Rules\RulesPackBuilder::class)->publish(summary: 'Tes');

    $this->getJson('/api/v1/health')->assertJsonPath('data.rules_version', $v->version);
});
