using System;
using System.Collections.Generic;
using System.Linq;

namespace Catalog;

public enum SortOrder
{
    Newest,
    Oldest,
    Cheapest,
}

public sealed record Listing(string Title, string Category, decimal Price, DateTime Listed);

public static class Sorter
{
    public static IReadOnlyList<Listing> Sort(IEnumerable<Listing> listings, SortOrder order) => order switch
    {
        SortOrder.Newest => listings.OrderByDescending(l => l.Listed).ToList(),
        SortOrder.Oldest => listings.OrderBy(l => l.Listed).ToList(),
        SortOrder.Cheapest => listings.OrderBy(l => l.Price).ToList(),
        _ => throw new InvalidOperationException($"no sorting for {order}"),
    };
}
