using System;

namespace Hotel;

/// <summary>A guest's stay in one room, from the check-in day to the check-out day.</summary>
public sealed class Stay
{
    public Stay(string guest, DateOnly checkIn, DateOnly checkOut)
    {
        if (string.IsNullOrWhiteSpace(guest))
        {
            throw new ArgumentException("a stay needs a guest", nameof(guest));
        }
        if (checkOut <= checkIn)
        {
            throw new ArgumentException("check-out must come after check-in", nameof(checkOut));
        }
        Guest = guest;
        CheckIn = checkIn;
        CheckOut = checkOut;
    }

    public string Guest { get; }

    public DateOnly CheckIn { get; }

    public DateOnly CheckOut { get; }

    /// <summary>The nights charged: the guest sleeps from check-in to the night before check-out.</summary>
    public int Nights => CheckOut.DayNumber - CheckIn.DayNumber;
}
