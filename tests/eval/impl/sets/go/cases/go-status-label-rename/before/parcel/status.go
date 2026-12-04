package parcel

// Status is where a parcel is.
type Status int

const (
	Pending Status = iota
	Shipped
	Delivered
	Returned
)

var all = []Status{Pending, Shipped, Delivered, Returned}

// String returns the label shown to customers.
func (s Status) String() string {
	switch s {
	case Pending:
		return "pending"
	case Shipped:
		return "shipped"
	case Delivered:
		return "delivered"
	case Returned:
		return "returned"
	}
	return "unknown"
}

// ParseStatus returns the status whose label is label.
func ParseStatus(label string) (Status, bool) {
	for _, s := range all {
		if s.String() == label {
			return s, true
		}
	}
	return 0, false
}

// Labels returns the labels of all statuses, for the search filter.
func Labels() []string {
	labels := make([]string, 0, len(all))
	for _, s := range all {
		labels = append(labels, s.String())
	}
	return labels
}

// Final reports whether the parcel will not move any more.
func (s Status) Final() bool {
	return s == Delivered || s == Returned
}
