package catalog;

public final class PagesTest {
    public static void main(String[] args) {
        lastPageRoundsUp();
        lastPageRejectsBadSizes();
        System.out.println("PagesTest: ok");
    }

    static void lastPageRoundsUp() {
        check(Pages.lastPage(5, 2) == 3, "5 items in pages of 2");
        check(Pages.lastPage(4, 2) == 2, "4 items in pages of 2");
        check(Pages.lastPage(0, 2) == 0, "no items");
    }

    static void lastPageRejectsBadSizes() {
        checkThrows(() -> Pages.lastPage(5, 0), "size 0");
        checkThrows(() -> Pages.lastPage(5, Pages.MAX_SIZE + 1), "size over the max");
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
