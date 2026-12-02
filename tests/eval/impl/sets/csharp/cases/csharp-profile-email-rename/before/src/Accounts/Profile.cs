namespace Accounts;

/// <summary>A member's profile as the account pages show and edit it.</summary>
public sealed record Profile(string Id, string Name, string? Email)
{
    /// <summary>Whether the newsletter can reach the member.</summary>
    public bool CanBeMailed => !string.IsNullOrWhiteSpace(Email);
}
