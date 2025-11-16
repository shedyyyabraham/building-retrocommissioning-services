(define-constant contract-owner tx-sender)

(define-constant err-unauthorized (err u100))
(define-constant err-invalid-building (err u101))
(define-constant err-invalid-improvements (err u102))
(define-constant err-assessment-not-found (err u103))

(define-data-var total-energy-savings uint u0)
(define-data-var total-cost-reduction uint u0)
(define-data-var assessment-count uint u0)

(define-map buildings
  { building-id: uint }
  { owner: principal, location: uint, initial-energy-cost: uint, status: (string-ascii 20) }
)

(define-map system-tests
  { test-id: uint }
  { building-id: uint, hvac-rating: uint, insulation-rating: uint, lighting-efficiency: uint, test-date: uint }
)

(define-map operational-improvements
  { improvement-id: uint }
  { building-id: uint, improvement-type: (string-ascii 30), estimated-savings: uint, implementation-status: (string-ascii 15) }
)

(define-map energy-assessments
  { assessment-id: uint }
  { building-id: uint, baseline-consumption: uint, recommended-consumption: uint, potential-savings-percent: uint, verified: bool }
)

(define-map commissioning-records
  { commission-id: uint }
  { building-id: uint, completion-date: uint, verified-by: principal, performance-verified: bool }
)

(define-public (register-building (building-id uint) (location uint) (initial-energy-cost uint))
  (begin
    (asserts! (> initial-energy-cost u0) (err u104))
    (asserts! (is-none (map-get? buildings { building-id: building-id })) (err u105))
    (map-set buildings
      { building-id: building-id }
      { owner: tx-sender, location: location, initial-energy-cost: initial-energy-cost, status: "registered" }
    )
    (ok true)
  )
)

(define-public (perform-system-test (test-id uint) (building-id uint) (hvac-rating uint) (insulation-rating uint) (lighting-efficiency uint))
  (begin
    (asserts! (is-some (map-get? buildings { building-id: building-id })) err-invalid-building)
    (asserts! (and (>= hvac-rating u1) (>= insulation-rating u1) (>= lighting-efficiency u1)) err-invalid-improvements)
    (map-set system-tests
      { test-id: test-id }
      { building-id: building-id, hvac-rating: hvac-rating, insulation-rating: insulation-rating, lighting-efficiency: lighting-efficiency, test-date: u0 }
    )
    (ok true)
  )
)

(define-public (add-operational-improvement (improvement-id uint) (building-id uint) (improvement-type (string-ascii 30)) (estimated-savings uint))
  (begin
    (asserts! (is-some (map-get? buildings { building-id: building-id })) err-invalid-building)
    (asserts! (> estimated-savings u0) (err u106))
    (map-set operational-improvements
      { improvement-id: improvement-id }
      { building-id: building-id, improvement-type: improvement-type, estimated-savings: estimated-savings, implementation-status: "planned" }
    )
    (ok true)
  )
)

(define-public (verify-energy-savings (assessment-id uint) (building-id uint) (baseline-consumption uint) (recommended-consumption uint) (potential-savings-percent uint))
  (begin
    (asserts! (is-some (map-get? buildings { building-id: building-id })) err-invalid-building)
    (asserts! (< recommended-consumption baseline-consumption) (err u107))
    (asserts! (<= potential-savings-percent u100) (err u108))
    (map-set energy-assessments
      { assessment-id: assessment-id }
      { building-id: building-id, baseline-consumption: baseline-consumption, recommended-consumption: recommended-consumption, potential-savings-percent: potential-savings-percent, verified: true }
    )
    (var-set total-energy-savings (+ (var-get total-energy-savings) (- baseline-consumption recommended-consumption)))
    (var-set assessment-count (+ (var-get assessment-count) u1))
    (ok true)
  )
)

(define-public (complete-commissioning (commission-id uint) (building-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? buildings { building-id: building-id })) err-invalid-building)
    (map-set commissioning-records
      { commission-id: commission-id }
      { building-id: building-id, completion-date: u0, verified-by: contract-owner, performance-verified: true }
    )
    (map-set buildings
      { building-id: building-id }
      (merge
        (unwrap-panic (map-get? buildings { building-id: building-id }))
        { status: "commissioned" }
      )
    )
    (ok true)
  )
)

(define-public (update-improvement-status (improvement-id uint) (new-status (string-ascii 15)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (let ((improvement (unwrap! (map-get? operational-improvements { improvement-id: improvement-id }) (err u109))))
      (begin
        (map-set operational-improvements
          { improvement-id: improvement-id }
          (merge improvement { implementation-status: new-status })
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-building-info (building-id uint))
  (map-get? buildings { building-id: building-id })
)

(define-read-only (get-system-test (test-id uint))
  (map-get? system-tests { test-id: test-id })
)

(define-read-only (get-improvement (improvement-id uint))
  (map-get? operational-improvements { improvement-id: improvement-id })
)

(define-read-only (get-energy-assessment (assessment-id uint))
  (map-get? energy-assessments { assessment-id: assessment-id })
)

(define-read-only (get-total-savings)
  (var-get total-energy-savings)
)

(define-read-only (get-assessment-count)
  (var-get assessment-count)
)
