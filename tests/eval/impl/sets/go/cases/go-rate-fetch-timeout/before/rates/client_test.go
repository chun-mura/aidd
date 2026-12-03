package rates

import (
	"errors"
	"testing"
)

type fixed map[string]float64

func (f fixed) Rate(code string) (float64, error) {
	r, ok := f[code]
	if !ok {
		return 0, errors.New("unknown currency")
	}
	return r, nil
}

func TestRate(t *testing.T) {
	c := NewClient(fixed{"USD": 150.5})
	if r, err := c.Rate("USD"); err != nil || r != 150.5 {
		t.Fatalf("Rate(USD) = %v, %v", r, err)
	}
	if _, err := c.Rate("EUR"); err == nil {
		t.Fatal("Rate(EUR) did not pass on the source's error")
	}
}

func TestRateBadCode(t *testing.T) {
	c := NewClient(fixed{"USD": 150.5})
	for _, code := range []string{"", "usd", "US", "USDT", "U$D"} {
		if _, err := c.Rate(code); !errors.Is(err, ErrBadCode) {
			t.Errorf("Rate(%q) error = %v", code, err)
		}
	}
}
