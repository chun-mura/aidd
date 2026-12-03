<?php

declare(strict_types=1);

namespace Notes\Blog;

final class Tag
{
    public function __construct(
        public readonly string $name,
        public readonly string $slug,
    ) {
    }

    public function url(): string
    {
        return '/tags/' . $this->slug;
    }
}
