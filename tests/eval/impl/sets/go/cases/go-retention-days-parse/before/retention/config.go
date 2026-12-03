package retention

import (
	"fmt"
	"strings"
)

// Config holds the settings of the log cleaner.
type Config struct {
	Days   int // logs older than this many days are deleted
	DryRun bool
}

// Default is used for the keys the settings file leaves out.
var Default = Config{Days: 30}

// Load reads "key=value" lines. Blank lines and lines starting with # are skipped.
func Load(lines []string) (Config, error) {
	c := Default
	for i, line := range lines {
		line = strings.TrimSpace(line)
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		key, value, ok := strings.Cut(line, "=")
		if !ok {
			return Config{}, fmt.Errorf("line %d: want key=value", i+1)
		}
		if err := c.Apply(strings.TrimSpace(key), strings.TrimSpace(value)); err != nil {
			return Config{}, fmt.Errorf("line %d: %w", i+1, err)
		}
	}
	return c, nil
}

// Apply sets one key from the settings file.
func (c *Config) Apply(key, value string) error {
	switch key {
	case "dry_run":
		switch value {
		case "true":
			c.DryRun = true
		case "false":
			c.DryRun = false
		default:
			return fmt.Errorf("dry_run: want true or false, got %q", value)
		}
	default:
		return fmt.Errorf("unknown key %q", key)
	}
	return nil
}
