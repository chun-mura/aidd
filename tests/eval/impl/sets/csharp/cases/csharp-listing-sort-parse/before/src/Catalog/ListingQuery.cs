using System.Collections.Generic;

namespace Catalog;

/// <summary>The query of the listing page, read from the URL's query string.</summary>
public sealed record ListingQuery(string? Category, SortOrder Order)
{
    /// <summary>Read the query. Missing parameters take their defaults.</summary>
    public static ListingQuery FromParams(IReadOnlyDictionary<string, string> query)
    {
        query.TryGetValue("category", out var category);
        return new ListingQuery(string.IsNullOrWhiteSpace(category) ? null : category.Trim(), SortOrder.Newest);
    }
}
