using System;

namespace Hotel;

public static class RoomCalendarTest
{
    public static void Main()
    {
        CountsTheNights();
        RefusesAStayWithoutNights();
        Console.WriteLine("RoomCalendarTest: ok");
    }

    static void CountsTheNights()
    {
        var calendar = new RoomCalendar("101");
        calendar.Book(new Stay("ann", new DateOnly(2026, 3, 1), new DateOnly(2026, 3, 4)));
        calendar.Book(new Stay("bob", new DateOnly(2026, 3, 10), new DateOnly(2026, 3, 11)));
        Check(calendar.NightsBooked() == 4, "nights");
    }

    static void RefusesAStayWithoutNights()
    {
        try
        {
            new Stay("ann", new DateOnly(2026, 3, 1), new DateOnly(2026, 3, 1));
        }
        catch (ArgumentException)
        {
            return;
        }
        throw new Exception("a stay without nights was accepted");
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
