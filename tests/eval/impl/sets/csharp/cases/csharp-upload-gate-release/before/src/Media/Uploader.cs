using System.Threading;
using System.Threading.Tasks;

namespace Media;

public interface IObjectStore
{
    Task PutAsync(string name, byte[] body, CancellationToken ct);
}

/// <summary>Sends the album uploads to the object store. One instance serves the whole app.</summary>
public sealed class Uploader
{
    private readonly IObjectStore _store;

    public Uploader(IObjectStore store)
    {
        _store = store;
    }

    /// <summary>Store the upload. An invalid upload is refused with the ArgumentException of ToBody.</summary>
    public async Task UploadAsync(Upload upload, CancellationToken ct)
    {
        await _store.PutAsync(upload.Name, upload.ToBody(), ct);
    }
}
