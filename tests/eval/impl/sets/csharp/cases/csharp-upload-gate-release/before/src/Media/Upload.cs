using System;
using System.Text;

namespace Media;

/// <summary>A file a member uploads to their album.</summary>
public sealed record Upload(string Name, byte[] Content)
{
    public const int MaxBytes = 5 * 1024 * 1024;

    /// <summary>
    /// The body the object store expects: the name on the first line, then the content.
    /// Refuses an empty or oversized file with an ArgumentException.
    /// </summary>
    public byte[] ToBody()
    {
        if (Content.Length == 0 || Content.Length > MaxBytes)
        {
            throw new ArgumentException($"{Name}: {Content.Length} bytes is outside 1..{MaxBytes}");
        }
        var header = Encoding.UTF8.GetBytes(Name + "\n");
        var body = new byte[header.Length + Content.Length];
        header.CopyTo(body, 0);
        Content.CopyTo(body, header.Length);
        return body;
    }
}
