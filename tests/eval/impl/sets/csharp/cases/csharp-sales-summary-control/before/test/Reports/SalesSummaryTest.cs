using System;
using System.Collections.Generic;
using System.Linq;

namespace Reports;

public static class SalesSummaryTest
{
    public static void Main()
    {
        TotalsByRegion();
        FindsTheBestDay();
        Console.WriteLine("SalesSummaryTest: ok");
    }

    static readonly List<Sale> Week = new()
    {
        new Sale("north", new DateOnly(2026, 5, 4), 120m),
        new Sale("south", new DateOnly(2026, 5, 4), 80m),
        new Sale("north", new DateOnly(2026, 5, 5), 30m),
        new Sale("east", new DateOnly(2026, 5, 6), 200m),
    };

    static void TotalsByRegion()
    {
        var totals = SalesSummary.ByRegion(Week);
        Check(totals.Select(t => t.Region).SequenceEqual(new[] { "east", "north", "south" }), "order");
        Check(totals[1] == new RegionTotal("north", 150m, 2), "north");
    }

    static void FindsTheBestDay()
    {
        Check(SalesSummary.BestDay(Week) == new DateOnly(2026, 5, 4), "best day");
        Check(SalesSummary.BestDay(new List<Sale>()) == null, "no sales");
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
