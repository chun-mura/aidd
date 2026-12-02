using System;
using System.Collections.Generic;

namespace Hotel;

/// <summary>The stays booked in one room.</summary>
public sealed class RoomCalendar
{
    private readonly List<Stay> _stays = new();

    public RoomCalendar(string room)
    {
        Room = room;
    }

    public string Room { get; }

    public IReadOnlyList<Stay> Stays => _stays;

    public void Book(Stay stay)
    {
        ArgumentNullException.ThrowIfNull(stay);
        _stays.Add(stay);
    }

    public int NightsBooked()
    {
        var nights = 0;
        foreach (var stay in _stays)
        {
            nights += stay.Nights;
        }
        return nights;
    }
}
