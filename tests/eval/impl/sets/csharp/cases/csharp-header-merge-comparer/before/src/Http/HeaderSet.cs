using System;
using System.Collections.Generic;

namespace Http;

/// <summary>The headers of an outgoing request.</summary>
public sealed class HeaderSet
{
    private readonly Dictionary<string, string> _values;

    public HeaderSet()
        : this(new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase))
    {
    }

    private HeaderSet(Dictionary<string, string> values)
    {
        _values = values;
    }

    public int Count => _values.Count;

    public string? Get(string name) => _values.TryGetValue(name, out var value) ? value : null;

    public HeaderSet Set(string name, string value)
    {
        if (string.IsNullOrWhiteSpace(name) || name.Contains(':'))
        {
            throw new ArgumentException($"not a header name: '{name}'", nameof(name));
        }
        _values[name] = value;
        return this;
    }

    /// <summary>A copy that can be changed without changing this set.</summary>
    public HeaderSet Clone() => new(new Dictionary<string, string>(_values, _values.Comparer));

    /// <summary>The header lines in the order the names were first set.</summary>
    public IEnumerable<string> Lines()
    {
        foreach (var (name, value) in _values)
        {
            yield return $"{name}: {value}";
        }
    }
}
