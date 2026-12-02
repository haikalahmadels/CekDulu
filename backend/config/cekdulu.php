<?php

return [
    // true → external services use Fake*Client (no internet/quota needed). See ARCHITECTURE §13.1.
    'fake_externals' => (bool) env('CEKDULU_FAKE_EXTERNALS', false),
];
