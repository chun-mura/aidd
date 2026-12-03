package parcel

import "fmt"

// Parcel is one shipment tracked for a customer.
type Parcel struct {
	TrackingNo string
	Status     Status
}

// Notice returns the e-mail subject sent when p's status changes.
func Notice(p Parcel) string {
	if p.Status.Final() {
		return fmt.Sprintf("Parcel %s: %v (no further updates)", p.TrackingNo, p.Status)
	}
	return fmt.Sprintf("Parcel %s: %v", p.TrackingNo, p.Status)
}
