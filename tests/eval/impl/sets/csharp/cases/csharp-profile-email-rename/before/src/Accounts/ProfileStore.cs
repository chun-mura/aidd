using System;
using System.Collections.Generic;
using System.IO;
using System.Text.Json;

namespace Accounts;

/// <summary>Keeps each member's profile as a JSON file named after the member's id.</summary>
public sealed class ProfileStore
{
    private readonly string _dir;

    public ProfileStore(string dir)
    {
        _dir = dir;
        Directory.CreateDirectory(dir);
    }

    public void Save(Profile profile) =>
        File.WriteAllText(PathOf(profile.Id), JsonSerializer.Serialize(profile));

    public Profile? Load(string id)
    {
        var path = PathOf(id);
        return File.Exists(path) ? JsonSerializer.Deserialize<Profile>(File.ReadAllText(path)) : null;
    }

    /// <summary>The addresses the monthly newsletter goes to, in ordinal order.</summary>
    public List<string> MailingList()
    {
        var addresses = new List<string>();
        foreach (var path in Directory.GetFiles(_dir, "*.json"))
        {
            var profile = JsonSerializer.Deserialize<Profile>(File.ReadAllText(path));
            if (profile is { CanBeMailed: true })
            {
                addresses.Add(profile.Email!.Trim());
            }
        }
        addresses.Sort(StringComparer.Ordinal);
        return addresses;
    }

    private string PathOf(string id) => Path.Combine(_dir, id + ".json");
}
