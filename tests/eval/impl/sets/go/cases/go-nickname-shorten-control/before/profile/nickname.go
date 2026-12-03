package profile

import (
	"strings"
	"unicode/utf8"
)

// MaxNickname is the most characters (runes) a nickname may have.
const MaxNickname = 30

// ValidNickname reports whether nick can be registered: valid UTF-8, 1 to
// MaxNickname runes, and no line breaks or tabs.
func ValidNickname(nick string) bool {
	if !utf8.ValidString(nick) {
		return false
	}
	n := utf8.RuneCountInString(nick)
	if n < 1 || n > MaxNickname {
		return false
	}
	return !strings.ContainsAny(nick, "\t\r\n")
}
