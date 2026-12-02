using System;
using System.Collections.Generic;
using System.Linq;

namespace Billing;

public static class LedgerTest
{
    static readonly DateOnly Today = new(2026, 4, 15);

    public static void Main()
    {
        FindsAnInvoice();
        ListsTheOverdueInvoices();
        Console.WriteLine("LedgerTest: ok");
    }

    static Ledger Sample()
    {
        var ledger = new Ledger();
        ledger.Add(new Invoice("A-1", "ann", 100m, new DateOnly(2026, 4, 1)));
        ledger.Add(new Invoice("A-2", "bob", 250m, new DateOnly(2026, 4, 30)));
        ledger.Add(new Invoice("A-3", "cid", 40m, new DateOnly(2026, 4, 10)));
        return ledger;
    }

    static void FindsAnInvoice()
    {
        Check(Sample().Get("A-2").Customer == "bob", "get");
        try
        {
            Sample().Get("Z-9");
        }
        catch (KeyNotFoundException)
        {
            return;
        }
        throw new Exception("found a missing invoice");
    }

    static void ListsTheOverdueInvoices()
    {
        var ledger = Sample();
        Check(ledger.Overdue(Today).Select(i => i.Number).SequenceEqual(new[] { "A-1", "A-3" }), "overdue");
        ledger.MarkReminded("A-1");
        Check(ledger.Overdue(Today).Select(i => i.Number).SequenceEqual(new[] { "A-3" }), "reminded ones are skipped");
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
