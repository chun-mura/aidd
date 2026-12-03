<?php

declare(strict_types=1);

namespace Inn\Hotel;

final class RoomSearch
{
    /**
     * Filter the free rooms by the front desk's search form. The values arrive as strings, as
     * in $_GET.
     *
     * @param list<Room> $rooms
     * @param array<string, string> $query
     * @return list<Room>
     */
    public function filter(array $rooms, array $query): array
    {
        if (isset($query['beds'])) {
            $beds = (int) $query['beds'];
            $rooms = array_filter($rooms, static fn (Room $room): bool => $room->beds >= $beds);
        }
        return array_values($rooms);
    }
}
