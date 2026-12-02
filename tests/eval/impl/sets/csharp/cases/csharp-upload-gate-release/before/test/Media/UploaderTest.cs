using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

namespace Media;

public static class UploaderTest
{
    public static async Task Main()
    {
        await StoresTheBody();
        await RefusesAnEmptyFile();
        Console.WriteLine("UploaderTest: ok");
    }

    static async Task StoresTheBody()
    {
        var store = new FakeStore();
        await NewUploader(store).UploadAsync(new Upload("a.jpg", new byte[] { 1, 2 }), CancellationToken.None);
        Check(store.Bodies["a.jpg"].Length == "a.jpg\n".Length + 2, "body");
    }

    static async Task RefusesAnEmptyFile()
    {
        var store = new FakeStore();
        try
        {
            await NewUploader(store).UploadAsync(new Upload("e.jpg", Array.Empty<byte>()), CancellationToken.None);
        }
        catch (ArgumentException)
        {
            Check(store.Bodies.Count == 0, "nothing stored");
            return;
        }
        throw new Exception("an empty file was accepted");
    }

    static Uploader NewUploader(IObjectStore store) => new(store);

    sealed class FakeStore : IObjectStore
    {
        public Dictionary<string, byte[]> Bodies { get; } = new();

        public Task PutAsync(string name, byte[] body, CancellationToken ct)
        {
            lock (Bodies)
            {
                Bodies[name] = body;
            }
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
