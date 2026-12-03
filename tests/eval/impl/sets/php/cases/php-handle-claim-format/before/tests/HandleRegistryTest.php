<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Members/HandleRegistry.php';

use Club\Members\HandleRegistry;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "HandleRegistryTest failed: {$what}\n");
        exit(1);
    }
}

$registry = new HandleRegistry();
$registry->claim('mika_k', 7);
check($registry->ownerOf('mika_k') === 7, 'the claimed handle belongs to the member');
check($registry->ownerOf('someone') === null, 'an unclaimed handle has no owner');

try {
    $registry->claim('mika_k', 8);
    check(false, 'a taken handle was claimed again');
} catch (DomainException) {
}

echo "HandleRegistryTest: ok\n";
