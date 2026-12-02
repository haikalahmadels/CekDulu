<?php

namespace App\Services\Rules;

use App\Models\RulesVersion;
use Throwable;

/**
 * Read access to the current rules pack: the latest published version, or the
 * base file before anything is published (fresh install, tests).
 */
class RulesPack
{
    private ?array $pack = null;

    public function __construct(private readonly string $basePath) {}

    public function all(): array
    {
        if ($this->pack !== null) {
            return $this->pack;
        }
        try {
            $published = RulesVersion::latestPublished()?->pack_json;
        } catch (Throwable) {
            $published = null; // no database or table yet: use the base file
        }

        return $this->pack = json_decode($published ?? file_get_contents($this->basePath), true, flags: JSON_THROW_ON_ERROR);
    }

    /** The shipped base file, identical to the app's bundled asset. */
    public function base(): array
    {
        return json_decode(file_get_contents($this->basePath), true, flags: JSON_THROW_ON_ERROR);
    }

    /** @return list<string> */
    public function list(string $name): array
    {
        return $this->all()['keyword_lists'][$name] ?? [];
    }

    /** @return list<array{name: string, keywords: list<string>, official_domains: list<string>}> */
    public function brands(): array
    {
        return $this->all()['brands'] ?? [];
    }

    public function forget(): void
    {
        $this->pack = null;
    }
}
