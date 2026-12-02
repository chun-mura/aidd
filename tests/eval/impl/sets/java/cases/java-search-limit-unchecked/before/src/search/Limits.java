package search;

/** Limits on the number of results one search returns. */
public final class Limits {
    public static final int DEFAULT = 20;
    public static final int MAX = 100;

    private Limits() {
    }

    /** Reject a limit outside 1..MAX: the index answers too slowly for larger ones. */
    public static int check(int limit) {
        if (limit < 1 || limit > MAX) {
            throw new IllegalArgumentException("limit must be 1.." + MAX + ": " + limit);
        }
        return limit;
    }
}
