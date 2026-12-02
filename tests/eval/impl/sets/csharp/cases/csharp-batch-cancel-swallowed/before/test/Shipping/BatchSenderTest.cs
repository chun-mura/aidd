using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;

namespace Shipping;

public static class BatchSenderTest
{
    public static async Task Main()
    {
        await SendsEveryBatchInOrder();
        Console.WriteLine("BatchSenderTest: ok");
    }

    static async Task SendsEveryBatchInOrder()
    {
        var target = new FakeTarget();
        var report = await new BatchSender(target).SendAllAsync(Batches(3), CancellationToken.None);
        Check(target.Received.SequenceEqual(new[] { 1, 2, 3 }), "order");
        Check(report.Sent.SequenceEqual(new[] { 1, 2, 3 }) && report.Failed.Count == 0, "report");
    }

    static List<Batch> Batches(int count) =>
        Enumerable.Range(1, count).Select(id => new Batch(id, new[] { $"parcel-{id}" })).ToList();

    sealed class FakeTarget : IBatchTarget
    {
        public List<int> Received { get; } = new();

        public Task SendAsync(Batch batch, CancellationToken ct)
        {
            ct.ThrowIfCancellationRequested();
            Received.Add(batch.Id);
            return Task.CompletedTask;
        }
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
