using System;
using System.Globalization;

namespace Stores;

/// <summary>The hours a store is open on a day. Stores close before midnight.</summary>
public sealed record OpeningHours
{
    public OpeningHours(TimeOnly opens, TimeOnly closes)
    {
        if (closes <= opens)
        {
            throw new ArgumentException("a store closes after it opens", nameof(closes));
        }
        Opens = opens;
        Closes = closes;
    }

    public TimeOnly Opens { get; }

    public TimeOnly Closes { get; }

    /// <summary>Open from the opening minute up to, but not including, the closing minute.</summary>
    public bool IsOpenAt(TimeOnly time) => time >= Opens && time < Closes;

    public override string ToString() =>
        $"{Opens.ToString("HH:mm", CultureInfo.InvariantCulture)}-{Closes.ToString("HH:mm", CultureInfo.InvariantCulture)}";
}
