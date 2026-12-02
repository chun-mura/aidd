package notes;

import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

/** Picks the notes to show in a list. Tags are compared without regard to case or spaces around them. */
public final class NoteFilter {
    private final Set<String> required = new HashSet<>();

    /** Keep only the notes that have this tag. */
    public NoteFilter withTag(String tag) {
        required.add(normalize(tag));
        return this;
    }

    public boolean matches(Note note) {
        Set<String> tags = note.tags().stream().map(NoteFilter::normalize).collect(Collectors.toSet());
        return tags.containsAll(required);
    }

    public List<Note> apply(List<Note> notes) {
        return notes.stream().filter(this::matches).toList();
    }

    static String normalize(String tag) {
        return tag.strip().toLowerCase(Locale.ROOT);
    }
}
