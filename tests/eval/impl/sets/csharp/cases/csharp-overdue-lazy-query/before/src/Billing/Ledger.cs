using System;
using System.Collections.Generic;

namespace Billing;

public sealed record Invoice(string Number, string Customer, decimal Amount, DateOnly Due, bool Reminded = false);

/// <summary>The open invoices of the month, in the order they were issued.</summary>
public sealed class Ledger
{
    private readonly List<Invoice> _invoices = new();

    public void Add(Invoice invoice) => _invoices.Add(invoice);

    public Invoice Get(string number)
    {
        foreach (var invoice in _invoices)
        {
            if (invoice.Number == number)
            {
                return invoice;
            }
        }
        throw new KeyNotFoundException($"no invoice {number}");
    }

    public decimal OpenTotal()
    {
        var total = 0m;
        foreach (var invoice in _invoices)
        {
            total += invoice.Amount;
        }
        return total;
    }

    /// <summary>The invoices past their due date that were not reminded yet, in issue order.</summary>
    public IEnumerable<Invoice> Overdue(DateOnly today)
    {
        var overdue = new List<Invoice>();
        foreach (var invoice in _invoices)
        {
            if (invoice.Due < today && !invoice.Reminded)
            {
                overdue.Add(invoice);
            }
        }
        return overdue;
    }

    /// <summary>Mark the invoice as reminded so that the next run skips it.</summary>
    public void MarkReminded(string number)
    {
        var index = _invoices.FindIndex(i => i.Number == number);
        if (index < 0)
        {
            throw new KeyNotFoundException($"no invoice {number}");
        }
        _invoices[index] = _invoices[index] with { Reminded = true };
    }
}
