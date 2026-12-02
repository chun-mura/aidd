using System;
using System.Linq;

namespace Http;

public static class HeaderSetTest
{
    public static void Main()
    {
        NamesIgnoreCase();
        CloneIsSeparate();
        Console.WriteLine("HeaderSetTest: ok");
    }

    static HeaderSet Defaults() =>
        new HeaderSet().Set("Accept", "application/json").Set("User-Agent", "shop-client/2.1");

    static void NamesIgnoreCase()
    {
        var headers = Defaults().Set("accept", "text/csv");
        Check(headers.Count == 2, "one accept header");
        Check(headers.Get("ACCEPT") == "text/csv", "replaced");
    }

    static void CloneIsSeparate()
    {
        var defaults = Defaults();
        var copy = defaults.Clone().Set("X-Trace", "1");
        Check(defaults.Get("X-Trace") == null && copy.Get("x-trace") == "1", "clone");
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
