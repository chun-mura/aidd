<?php

declare(strict_types=1);

namespace Club\Members;

/**
 * The @handles members are mentioned by. One handle belongs to one member.
 */
final class HandleRegistry
{
    /** @var array<string, int> handle => member id */
    private array $owners = [];

    public function claim(string $handle, int $memberId): void
    {
        if (isset($this->owners[$handle])) {
            throw new \DomainException("@{$handle} is taken");
        }
        $this->owners[$handle] = $memberId;
    }

    public function ownerOf(string $handle): ?int
    {
        return $this->owners[$handle] ?? null;
    }
}
