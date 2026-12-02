package game;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/** The players of the season, in the order they joined. Names are unique. */
public final class Roster {
    private final List<Player> players = new ArrayList<>();

    public void join(Player player) {
        for (Player p : players) {
            if (p.name().equals(player.name())) {
                throw new IllegalArgumentException("name already taken: " + player.name());
            }
        }
        players.add(player);
    }

    public List<Player> players() {
        return List.copyOf(players);
    }

    /** The line shown above the scoreboard. */
    public String summary() {
        return "Leaders: " + String.join(", ", Leaderboard.top(players(), 3));
    }

    public int scoreOf(String name) {
        Map<String, Integer> scores = Leaderboard.scores(players());
        Integer score = scores.get(name);
        if (score == null) {
            throw new IllegalArgumentException("no player " + name);
        }
        return score;
    }
}
