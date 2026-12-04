package digest

import "strings"

// Manifest returns the lines "<digest>  <path>" for paths, in the order of
// paths, in the format that sha256sum -c reads.
func Manifest(paths []string) (string, error) {
	sums, err := Files(paths)
	if err != nil {
		return "", err
	}
	var b strings.Builder
	for i, p := range paths {
		b.WriteString(sums[i] + "  " + p + "\n")
	}
	return b.String(), nil
}
