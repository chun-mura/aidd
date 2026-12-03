<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Reports/OrderRow.php';
require_once __DIR__ . '/../src/Reports/NightlyExport.php';

use Shop\Reports\NightlyExport;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "NightlyExportTest failed: {$what}\n");
        exit(1);
    }
}

$dir = sys_get_temp_dir() . '/nightly-export-' . bin2hex(random_bytes(6));
mkdir($dir);

$count = (new NightlyExport($dir))->run([
    ['id' => 1, 'customer' => 'Aoki', 'total_cents' => 1250],
    ['id' => 2, 'customer' => 'Baba', 'total_cents' => 99],
]);
check($count === 2, 'two orders written');
check(file_get_contents($dir . '/orders.csv') === "1,Aoki,12.50\n2,Baba,0.99\n", 'the file');

echo "NightlyExportTest: ok\n";
