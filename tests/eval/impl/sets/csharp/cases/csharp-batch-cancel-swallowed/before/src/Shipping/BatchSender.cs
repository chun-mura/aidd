using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

namespace Shipping;

public sealed record SendReport(IReadOnlyList<int> Sent, IReadOnlyList<int> Failed);

/// <summary>The nightly job that hands the day's parcels to the carrier.</summary>
public sealed class BatchSender
{
    private readonly IBatchTarget _target;

    public BatchSender(IBatchTarget target)
    {
        _target = target;
    }

    /// <summary>
    /// Send the batches in order. Cancelling the token (the host is shutting down) stops the run
    /// with an OperationCanceledException; the job keeps the unsent batches for its next run.
    /// </summary>
    public async Task<SendReport> SendAllAsync(IReadOnlyList<Batch> batches, CancellationToken ct)
    {
        var sent = new List<int>();
        foreach (var batch in batches)
        {
            await _target.SendAsync(batch, ct);
            sent.Add(batch.Id);
        }
        return new SendReport(sent, Array.Empty<int>());
    }
}
