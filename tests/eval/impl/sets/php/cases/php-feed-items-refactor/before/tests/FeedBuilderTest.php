<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Feed/Post.php';
require_once __DIR__ . '/../src/Feed/FeedBuilder.php';

use Blog\Feed\FeedBuilder;
use Blog\Feed\Post;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FeedBuilderTest failed: {$what}\n");
        exit(1);
    }
}

function post(int $id, bool $draft): Post
{
    return new Post($id, "記事 {$id}", $draft, new DateTimeImmutable('2026-11-0' . $id . 'T09:00:00+09:00'));
}

$json = (new FeedBuilder())->toJson([post(2, false), post(1, false)]);
check(
    $json === '{"items":[{"id":2,"title":"記事 2","published_at":"2026-11-02T09:00:00+09:00"},'
        . '{"id":1,"title":"記事 1","published_at":"2026-11-01T09:00:00+09:00"}]}',
    'two posts, newest first',
);

echo "FeedBuilderTest: ok\n";
