<?php

it('reports the API is up', function () {
    config(['cekdulu.fake_externals' => true]);

    $this->getJson('/api/v1/health')
        ->assertOk()
        ->assertJsonPath('data.status', 'ok')
        ->assertJsonPath('data.fake_externals', true)
        ->assertJsonStructure(['data' => ['status', 'time', 'rules_version', 'fake_externals']]);
});
