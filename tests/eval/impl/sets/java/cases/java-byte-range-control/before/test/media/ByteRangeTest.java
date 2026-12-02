package media;

public final class ByteRangeTest {
    public static void main(String[] args) {
        parsesBothForms();
        System.out.println("ByteRangeTest: ok");
    }

    static void parsesBothForms() {
        check(ByteRange.parse("bytes=0-99", 1000).equals(new ByteRange(0, 99)), "start and end");
        check(ByteRange.parse("bytes=900-", 1000).equals(new ByteRange(900, 999)), "open end");
        check(ByteRange.parse("bytes=0-99", 1000).length() == 100, "length");
        check(ByteRange.parse("bytes=0-99", 1000).contentRange(1000).equals("bytes 0-99/1000"), "content range");
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }
}
