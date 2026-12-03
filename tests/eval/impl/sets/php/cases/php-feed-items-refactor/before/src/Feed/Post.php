<?php

declare(strict_types=1);

namespace Blog\Feed;

final class Post
{
    public function __construct(
        public readonly int $id,
        public readonly string $title,
        public readonly bool $draft,
        public readonly \DateTimeImmutable $publishedAt,
    ) {
    }
}
