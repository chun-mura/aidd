<?php

declare(strict_types=1);

namespace Inn\Hotel;

final class Room
{
    /**
     * @param string $number as on the door, for example "014" or "305"
     * @param int $floor the building numbers its floors from 0, the floor with the lobby
     */
    public function __construct(
        public readonly string $number,
        public readonly int $floor,
        public readonly int $beds,
    ) {
    }
}
