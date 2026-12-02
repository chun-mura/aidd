package search;

/** One search: the words to look for and how many results to return. */
public record SearchRequest(String query, int limit) {
    public SearchRequest {
        if (query == null || query.isBlank()) {
            throw new IllegalArgumentException("query is empty");
        }
    }

    /** A request with the default limit. */
    public static SearchRequest of(String query) {
        return new SearchRequest(query, Limits.DEFAULT);
    }

    /** A request with a limit the caller chose; the limit is checked against the index. */
    public static SearchRequest of(String query, int limit) {
        return new SearchRequest(query, Limits.check(limit));
    }
}
