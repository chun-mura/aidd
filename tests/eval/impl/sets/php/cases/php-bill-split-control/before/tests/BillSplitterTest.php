<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Bills/BillSplitter.php';

use Dining\Bills\BillSplitter;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "BillSplitterTest failed: {$what}\n");
        exit(1);
    }
}

check(BillSplitter::split(1000, 3) === [334, 333, 333], 'the left-over cent goes first');
check(BillSplitter::split(1001, 3) === [334, 334, 333], 'two left-over cents');
check(BillSplitter::split(900, 3) === [300, 300, 300], 'even');
check(BillSplitter::split(2, 4) === [1, 1, 0, 0], 'fewer cents than people');
check(BillSplitter::split(0, 2) === [0, 0], 'nothing to pay');

foreach ([[-1, 2], [100, 0]] as [$total, $people]) {
    try {
        BillSplitter::split($total, $people);
        check(false, "accepted {$total} for {$people}");
    } catch (InvalidArgumentException) {
    }
}

echo "BillSplitterTest: ok\n";
