using System;
using System.Collections.Generic;

namespace Reports;

public sealed record Sale(string Region, DateOnly Day, decimal Amount);

public sealed record RegionTotal(string Region, decimal Total, int Count);

/// <summary>The figures of the weekly sales report.</summary>
public static class SalesSummary
{
    /// <summary>The total of each region, largest first; equal totals by region name (ordinal).</summary>
    public static List<RegionTotal> ByRegion(IReadOnlyList<Sale> sales)
    {
        var totals = new Dictionary<string, (decimal Total, int Count)>();
        foreach (var sale in sales)
        {
            totals.TryGetValue(sale.Region, out var sum);
            totals[sale.Region] = (sum.Total + sale.Amount, sum.Count + 1);
        }
        var result = new List<RegionTotal>();
        foreach (var (region, sum) in totals)
        {
            result.Add(new RegionTotal(region, sum.Total, sum.Count));
        }
        result.Sort((a, b) => a.Total != b.Total ? b.Total.CompareTo(a.Total) : string.CompareOrdinal(a.Region, b.Region));
        return result;
    }

    /// <summary>The day with the largest takings (the earliest of equal days), or null without sales.</summary>
    public static DateOnly? BestDay(IReadOnlyList<Sale> sales)
    {
        if (sales.Count == 0)
        {
            return null;
        }
        var byDay = new Dictionary<DateOnly, decimal>();
        foreach (var sale in sales)
        {
            byDay.TryGetValue(sale.Day, out var sum);
            byDay[sale.Day] = sum + sale.Amount;
        }
        DateOnly best = default;
        var bestTotal = decimal.MinValue;
        foreach (var (day, total) in byDay)
        {
            if (total > bestTotal || (total == bestTotal && day < best))
            {
                (best, bestTotal) = (day, total);
            }
        }
        return best;
    }
}
