package search;

public final class SearchRequestTest {
    public static void main(String[] args) {
        defaultLimit();
        chosenLimitIsChecked();
        emptyQueryIsRejected();
        System.out.println("SearchRequestTest: ok");
    }

    static void defaultLimit() {
        check(SearchRequest.of("lamp").limit() == Limits.DEFAULT, "default limit");
    }

    static void chosenLimitIsChecked() {
        check(SearchRequest.of("lamp", 5).limit() == 5, "limit 5");
        checkThrows(() -> SearchRequest.of("lamp", 0), "limit 0");
        checkThrows(() -> SearchRequest.of("lamp", Limits.MAX + 1), "limit over the max");
    }

    static void emptyQueryIsRejected() {
        checkThrows(() -> SearchRequest.of(" "), "blank query");
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }

    static void checkThrows(Runnable body, String what) {
        try {
            body.run();
        } catch (IllegalArgumentException expected) {
            return;
        }
        throw new AssertionError("no IllegalArgumentException: " + what);
    }
}
