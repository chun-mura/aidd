package media;

/** A part of a file asked for with the HTTP Range header; both ends are included. */
public record ByteRange(long start, long end) {
    public long length() {
        return end - start + 1;
    }

    /** The Content-Range header value for a file of {@code size} bytes. */
    public String contentRange(long size) {
        return "bytes " + start + "-" + end + "/" + size;
    }

    /** Read a header of the form {@code bytes=<start>-<end>} or {@code bytes=<start>-}. */
    public static ByteRange parse(String header, long size) {
        String[] parts = header.substring("bytes=".length()).split("-", 2);
        long start = Long.parseLong(parts[0]);
        long end = parts[1].isEmpty() ? size - 1 : Long.parseLong(parts[1]);
        return new ByteRange(start, end);
    }
}
