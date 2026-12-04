package digest

import (
	"errors"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func write(t *testing.T, dir, name, body string) string {
	t.Helper()
	p := filepath.Join(dir, name)
	if err := os.WriteFile(p, []byte(body), 0o600); err != nil {
		t.Fatal(err)
	}
	return p
}

func TestManifest(t *testing.T) {
	dir := t.TempDir()
	a := write(t, dir, "a.txt", "abc")
	e := write(t, dir, "empty.txt", "")
	got, err := Manifest([]string{a, e})
	if err != nil {
		t.Fatal(err)
	}
	want := "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad  " + a + "\n" +
		"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  " + e + "\n"
	if got != want {
		t.Fatalf("Manifest = %q", got)
	}
}

func TestFilesMissing(t *testing.T) {
	dir := t.TempDir()
	a := write(t, dir, "a.txt", "abc")
	missing := filepath.Join(dir, "missing.txt")
	_, err := Files([]string{a, missing})
	if err == nil || !strings.Contains(err.Error(), missing) || !errors.Is(err, fs.ErrNotExist) {
		t.Fatalf("Files error = %v", err)
	}
}
