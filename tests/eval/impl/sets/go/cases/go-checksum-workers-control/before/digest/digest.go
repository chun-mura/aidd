package digest

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"io"
	"os"
)

// File returns the hex SHA-256 of the file at path.
func File(path string) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return "", err
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

// Files returns the digests of paths, in the order of paths. If a file cannot
// be read, it returns the error of the first such file in that order.
func Files(paths []string) ([]string, error) {
	sums := make([]string, len(paths))
	for i, p := range paths {
		sum, err := File(p)
		if err != nil {
			return nil, fmt.Errorf("digest %s: %w", p, err)
		}
		sums[i] = sum
	}
	return sums, nil
}
