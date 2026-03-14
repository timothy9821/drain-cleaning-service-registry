;; title: drain_cleaning_service_registry
;; version: 1.0.0
;; summary: Smart contract for Drain Cleaning Service Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-RATING u400)

(define-data-var service-counter uint u0)
(define-data-var admin principal tx-sender)

(define-map services
  { service-id: uint }
  {
    owner: principal,
    company-name: (string-ascii 50),
    phone: (string-ascii 20),
    service-area: (string-ascii 100),
    rating: uint,
    review-count: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map service-owners
  { owner: principal }
  { service-ids: (list 10 uint) }
)

(define-map reviews
  { service-id: uint, reviewer: principal }
  {
    rating: uint,
    comment: (string-ascii 200),
    created-at: uint
  }
)

(define-public (register-service (company-name (string-ascii 50)) (phone (string-ascii 20)) (service-area (string-ascii 100)))
  (let
    ((service-id (var-get service-counter)))
    (map-set services
      { service-id: service-id }
      {
        owner: tx-sender,
        company-name: company-name,
        phone: phone,
        service-area: service-area,
        rating: u0,
        review-count: u0,
        created-at: burn-block-height,
        is-active: true
      }
    )
    (var-set service-counter (+ service-id u1))
    (ok service-id)
  )
)

(define-public (submit-review (service-id uint) (rating uint) (comment (string-ascii 200)))
  (if (> rating u5)
    (err ERR-INVALID-RATING)
    (let
      ((service (map-get? services { service-id: service-id })))
      (if (is-none service)
        (err ERR-NOT-FOUND)
        (begin
          (map-set reviews
            { service-id: service-id, reviewer: tx-sender }
            {
              rating: rating,
              comment: comment,
              created-at: burn-block-height
            }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (deactivate-service (service-id uint))
  (let
    ((service (map-get? services { service-id: service-id })))
    (if (is-none service)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! service (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set services
            { service-id: service-id }
            (merge (unwrap! service (err ERR-NOT-FOUND)) { is-active: false })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (update-service-info (service-id uint) (phone (string-ascii 20)) (service-area (string-ascii 100)))
  (let
    ((service (map-get? services { service-id: service-id })))
    (if (is-none service)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! service (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set services
            { service-id: service-id }
            (merge (unwrap! service (err ERR-NOT-FOUND)) { phone: phone, service-area: service-area })
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-service-details (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-service-rating (service-id uint))
  (let
    ((service (map-get? services { service-id: service-id })))
    (if (is-none service)
      (err ERR-NOT-FOUND)
      (ok { rating: (get rating (unwrap! service (err ERR-NOT-FOUND))), review-count: (get review-count (unwrap! service (err ERR-NOT-FOUND))) })
    )
  )
)

(define-read-only (get-service-review (service-id uint) (reviewer principal))
  (map-get? reviews { service-id: service-id, reviewer: reviewer })
)
