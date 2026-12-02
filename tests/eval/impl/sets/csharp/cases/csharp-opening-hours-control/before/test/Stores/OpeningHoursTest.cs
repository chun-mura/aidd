using System;

namespace Stores;

public static class OpeningHoursTest
{
    public static void Main()
    {
        IsOpenBetweenTheTimes();
        RefusesClosingBeforeOpening();
        Console.WriteLine("OpeningHoursTest: ok");
    }

    static void IsOpenBetweenTheTimes()
    {
        var hours = new OpeningHours(new TimeOnly(9, 30), new TimeOnly(18, 0));
        Check(hours.IsOpenAt(new TimeOnly(9, 30)), "opening minute");
        Check(!hours.IsOpenAt(new TimeOnly(18, 0)), "closing minute");
        Check(hours.ToString() == "09:30-18:00", "text");
    }

    static void RefusesClosingBeforeOpening()
    {
        try
        {
            new OpeningHours(new TimeOnly(18, 0), new TimeOnly(9, 30));
        }
        catch (ArgumentException)
        {
            return;
        }
        throw new Exception("closing before opening was accepted");
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
