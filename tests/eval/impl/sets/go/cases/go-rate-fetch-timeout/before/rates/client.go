package rates

import "errors"

// Source is the exchange-rate provider's SDK. Its calls cannot be cancelled.
type Source interface {
	// Rate returns the price in yen of one unit of the currency code.
	Rate(code string) (float64, error)
}

// ErrBadCode means the currency code is not three upper-case ASCII letters.
var ErrBadCode = errors.New("rates: bad currency code")

// Client is what the price page calls for each request.
type Client struct {
	src Source
}

func NewClient(src Source) *Client {
	return &Client{src: src}
}

func validCode(code string) bool {
	if len(code) != 3 {
		return false
	}
	for i := 0; i < len(code); i++ {
		if code[i] < 'A' || code[i] > 'Z' {
			return false
		}
	}
	return true
}

// Rate returns the price in yen of one unit of code.
func (c *Client) Rate(code string) (float64, error) {
	if !validCode(code) {
		return 0, ErrBadCode
	}
	return c.src.Rate(code)
}
