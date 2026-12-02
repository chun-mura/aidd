using System;
using System.Collections.Generic;

namespace Catalog;

public static class ListingQueryTest
{
    public static void Main()
    {
        ReadsTheCategory();
        SortsByOrder();
        Console.WriteLine("ListingQueryTest: ok");
    }

    static void ReadsTheCategory()
    {
        var query = ListingQuery.FromParams(new Dictionary<string, string> { ["category"] = " books " });
        Check(query.Category == "books", "category");
        Check(query.Order == SortOrder.Newest, "newest by default");
        Check(ListingQuery.FromParams(new Dictionary<string, string>()).Category == null, "no category");
    }

    static void SortsByOrder()
    {
        var listings = new[]
        {
            new Listing("lamp", "home", 30m, new DateTime(2026, 1, 2)),
            new Listing("desk", "home", 120m, new DateTime(2026, 1, 3)),
            new Listing("mug", "home", 8m, new DateTime(2026, 1, 1)),
        };
        Check(Sorter.Sort(listings, SortOrder.Newest)[0].Title == "desk", "newest");
        Check(Sorter.Sort(listings, SortOrder.Oldest)[0].Title == "mug", "oldest");
        Check(Sorter.Sort(listings, SortOrder.Cheapest)[0].Title == "mug", "cheapest");
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
