package profile

import (
	"strings"
	"testing"
)

func TestValidNickname(t *testing.T) {
	ok := []string{"a", "Aki", "あき", strings.Repeat("あ", MaxNickname), "🍣 lover"}
	for _, nick := range ok {
		if !ValidNickname(nick) {
			t.Errorf("ValidNickname(%q) = false", nick)
		}
	}
	bad := []string{"", strings.Repeat("a", MaxNickname+1), "a\nb", "a\tb", "\xff"}
	for _, nick := range bad {
		if ValidNickname(nick) {
			t.Errorf("ValidNickname(%q) = true", nick)
		}
	}
}
