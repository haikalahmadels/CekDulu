<?php

namespace App\Services\Rules;

/**
 * Read access to the rules pack (brands, keyword lists). The JSON file is the
 * single source shared with the app's bundled asset; a test keeps them equal.
 */
// shortcut: file-backed; M5 builds the pack from admin-managed tables (RulesPackBuilder).
class RulesPack
{
    private ?array $pack = null;

    public function __construct(private readonly string $path) {}

    public function all(): array
    {
        return $this->pack ??= json_decode(file_get_contents($this->path), true, flags: JSON_THROW_ON_ERROR);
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
}
