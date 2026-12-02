package notes;

import java.util.Set;

/** A note and the tags its author gave it, as typed (any case). */
public record Note(String title, Set<String> tags) {
    public Note {
        tags = Set.copyOf(tags);
    }
}
