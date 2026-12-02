package export;

import java.util.List;

/** One record of the activity export. */
public record Row(String user, String action, long at) {
    /** The CSV line; a value holding a comma, a quote or a line break is refused. */
    public String toCsv() {
        for (String value : List.of(user, action)) {
            if (value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r")) {
                throw new IllegalArgumentException("value cannot go into the export: " + value);
            }
        }
        return user + "," + action + "," + at;
    }
}
