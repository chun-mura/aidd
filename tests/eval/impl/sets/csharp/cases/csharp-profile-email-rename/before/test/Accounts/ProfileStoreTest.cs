using System;
using System.IO;
using System.Linq;

namespace Accounts;

public static class ProfileStoreTest
{
    public static void Main()
    {
        var root = Path.Combine(Path.GetTempPath(), "profiles-" + Guid.NewGuid().ToString("N"));
        SavedProfileLoadsBack(Path.Combine(root, "a"));
        ReadsAProfileFile(Path.Combine(root, "b"));
        MailingListSkipsMembersWithoutEmail(Path.Combine(root, "c"));
        Console.WriteLine("ProfileStoreTest: ok");
    }

    static void SavedProfileLoadsBack(string dir)
    {
        var store = new ProfileStore(dir);
        store.Save(new Profile("m1", "Ann", "ann@example.com"));
        Check(store.Load("m1") == new Profile("m1", "Ann", "ann@example.com"), "round trip");
        Check(store.Load("m2") == null, "missing profile");
    }

    static void ReadsAProfileFile(string dir)
    {
        var store = new ProfileStore(dir);
        File.WriteAllText(Path.Combine(dir, "m1.json"), """{"Id":"m1","Name":"Ann","Email":"ann@example.com"}""");
        Check(store.Load("m1")?.Email == "ann@example.com", "email from the file");
    }

    static void MailingListSkipsMembersWithoutEmail(string dir)
    {
        var store = new ProfileStore(dir);
        store.Save(new Profile("m1", "Ann", "ann@example.com"));
        store.Save(new Profile("m2", "Bob", null));
        store.Save(new Profile("m3", "Cid", "cid@example.com"));
        Check(store.MailingList().SequenceEqual(new[] { "ann@example.com", "cid@example.com" }), "mailing list");
    }

    static void Check(bool ok, string what)
    {
        if (!ok)
        {
            throw new Exception(what);
        }
    }
}
