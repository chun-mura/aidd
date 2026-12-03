<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Hotel/Room.php';
require_once __DIR__ . '/../src/Hotel/RoomSearch.php';

use Inn\Hotel\Room;
use Inn\Hotel\RoomSearch;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "RoomSearchTest failed: {$what}\n");
        exit(1);
    }
}

/** @param list<Room> $rooms */
function numbers(array $rooms): array
{
    return array_map(static fn (Room $room): string => $room->number, $rooms);
}

$rooms = [new Room('014', 0, 2), new Room('105', 1, 1), new Room('203', 2, 3), new Room('208', 2, 2)];
$search = new RoomSearch();

check(numbers($search->filter($rooms, [])) === ['014', '105', '203', '208'], 'no filter');
check(numbers($search->filter($rooms, ['beds' => '2'])) === ['014', '203', '208'], 'two beds or more');

echo "RoomSearchTest: ok\n";
