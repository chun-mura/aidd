using System;

namespace Billing;

public interface IMailer
{
    void Send(string customer, string subject);
}

/// <summary>The daily run that reminds customers of their overdue invoices.</summary>
public sealed class Reminders
{
    private readonly Ledger _ledger;
    private readonly IMailer _mailer;

    public Reminders(Ledger ledger, IMailer mailer)
    {
        _ledger = ledger;
        _mailer = mailer;
    }

    /// <summary>Send one reminder per overdue invoice and return how many were sent.</summary>
    public int SendAll(DateOnly today)
    {
        var sent = 0;
        foreach (var invoice in _ledger.Overdue(today))
        {
            _mailer.Send(invoice.Customer, $"Invoice {invoice.Number} was due on {invoice.Due:yyyy-MM-dd}");
            _ledger.MarkReminded(invoice.Number);
            sent++;
        }
        return sent;
    }
}
