<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Blog/Tag.php';

use Notes\Blog\Tag;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "TagTest failed: {$what}\n");
        exit(1);
    }
}

check((new Tag('PHP 8.3', 'php-8-3'))->url() === '/tags/php-8-3', 'the url');

echo "TagTest: ok\n";
