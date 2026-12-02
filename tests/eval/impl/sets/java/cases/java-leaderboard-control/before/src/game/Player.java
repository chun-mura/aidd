package game;

/** A player of the season and the points they have so far. */
public record Player(String name, int score) {
    public Player {
        if (name == null || name.isBlank()) {
            throw new IllegalArgumentException("a player needs a name");
        }
    }
}
