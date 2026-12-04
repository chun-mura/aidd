package prefs

// Defaults are applied to a user who has not saved preferences yet.
func Defaults() Prefs {
	return Prefs{Email: true, Digest: "weekly"}
}

// Service is what the settings page and the mailer call.
type Service struct {
	store *Store
}

func NewService(st *Store) *Service {
	return &Service{store: st}
}

// Load returns the preferences to apply for id.
func (s *Service) Load(id string) (Prefs, error) {
	p, err := s.store.Get(id)
	if err == ErrNotFound {
		return Defaults(), nil
	}
	if err != nil {
		return Prefs{}, err
	}
	return p, nil
}

// WantsDigest reports whether the mailer sends id a digest.
func (s *Service) WantsDigest(id string) (bool, error) {
	p, err := s.Load(id)
	if err != nil {
		return false, err
	}
	return p.Email && p.Digest != "off", nil
}
