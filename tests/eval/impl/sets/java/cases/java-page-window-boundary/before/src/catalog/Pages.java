package catalog;

/** Page arithmetic for the product listing. */
public final class Pages {
    /** Largest page size the listing accepts. */
    public static final int MAX_SIZE = 100;

    private Pages() {
    }

    /**
     * Number of the last page for {@code total} items. Pages are numbered from 1 to this
     * number, both included; the last page may hold fewer than {@code size} items.
     */
    public static int lastPage(int total, int size) {
        checkSize(size);
        return (total + size - 1) / size;
    }

    static void checkSize(int size) {
        if (size < 1 || size > MAX_SIZE) {
            throw new IllegalArgumentException("page size must be 1.." + MAX_SIZE + ": " + size);
        }
    }
}
