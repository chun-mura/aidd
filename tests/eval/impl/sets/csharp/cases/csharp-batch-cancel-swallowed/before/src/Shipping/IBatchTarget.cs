using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

namespace Shipping;

public sealed record Batch(int Id, IReadOnlyList<string> Parcels);

/// <summary>Where the batches go: the carrier's intake API.</summary>
public interface IBatchTarget
{
    /// <summary>
    /// Send one batch. Throws HttpRequestException when the carrier refuses the batch or cannot
    /// be reached, and OperationCanceledException when the token is cancelled.
    /// </summary>
    Task SendAsync(Batch batch, CancellationToken ct);
}
