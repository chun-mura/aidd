package prefs

import (
	"errors"
	"strings"
	"sync"
)

// ErrNotFound means the user has never saved preferences.
var ErrNotFound = errors.New("prefs: not found")

// ErrBadID means the user ID is empty or contains white space.
var ErrBadID = errors.New("prefs: bad user id")

// ErrBadDigest means Digest is not one of "daily", "weekly" and "off".
var ErrBadDigest = errors.New("prefs: bad digest")

// Prefs are a user's notification settings.
type Prefs struct {
	Email  bool
	Push   bool
	Digest string // "daily", "weekly" or "off"
}

// Store keeps the preferences in memory, by user ID.
type Store struct {
	mu   sync.Mutex
	data map[string]Prefs
}

func NewStore() *Store {
	return &Store{data: make(map[string]Prefs)}
}

func checkID(id string) error {
	if id == "" || strings.ContainsAny(id, " \t\r\n") {
		return ErrBadID
	}
	return nil
}

// Get returns the saved preferences of id.
func (s *Store) Get(id string) (Prefs, error) {
	if err := checkID(id); err != nil {
		return Prefs{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	p, ok := s.data[id]
	if !ok {
		return Prefs{}, ErrNotFound
	}
	return p, nil
}

// Put saves the preferences of id.
func (s *Store) Put(id string, p Prefs) error {
	if err := checkID(id); err != nil {
		return err
	}
	switch p.Digest {
	case "daily", "weekly", "off":
	default:
		return ErrBadDigest
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	s.data[id] = p
	return nil
}
