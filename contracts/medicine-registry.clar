;; title: medicine-registry
;; version: 1.0.0
;; summary: Maintains immutable records of pharmaceutical products from manufacturer to patient with batch tracking
;; description: This contract manages the registration and tracking of medicines throughout the supply chain,
;; ensuring authenticity and preventing counterfeits by maintaining comprehensive records of all pharmaceutical products.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-transfer (err u106))

;; Data Variables
(define-data-var batch-counter uint u0)
(define-data-var medicine-counter uint u0)
(define-data-var manufacturer-counter uint u0)

;; Data Maps

;; Manufacturer registry
(define-map manufacturers
  principal
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    country: (string-ascii 50),
    registered-at: uint,
    is-active: bool
  }
)

;; Medicine batch information
(define-map medicine-batches
  uint
  {
    batch-number: (string-ascii 50),
    medicine-name: (string-ascii 100),
    manufacturer: principal,
    manufacture-date: uint,
    expiration-date: uint,
    quantity: uint,
    dosage: (string-ascii 50),
    active-ingredient: (string-ascii 100),
    created-at: uint
  }
)

;; Individual medicine unit tracking
(define-map medicine-units
  uint
  {
    batch-id: uint,
    serial-number: (string-ascii 50),
    current-owner: principal,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Supply chain tracking
(define-map supply-chain-events
  { medicine-id: uint, event-id: uint }
  {
    from-owner: principal,
    to-owner: principal,
    location: (string-ascii 100),
    timestamp: uint,
    event-type: (string-ascii 30)
  }
)

;; Event counter for each medicine unit
(define-map medicine-event-counter
  uint
  uint
)

;; Authorized distributors
(define-map authorized-distributors
  principal
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    authorized-at: uint,
    is-active: bool
  }
)

;; Public Functions

;; Register a new manufacturer
(define-public (register-manufacturer (name (string-ascii 100)) (license-number (string-ascii 50)) (country (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? manufacturers tx-sender)) err-already-exists)
    (ok (map-set manufacturers tx-sender
      {
        name: name,
        license-number: license-number,
        country: country,
        registered-at: stacks-block-height,
        is-active: true
      }
    ))
  )
)

;; Register a new medicine batch
(define-public (register-batch 
    (batch-number (string-ascii 50))
    (medicine-name (string-ascii 100))
    (manufacture-date uint)
    (expiration-date uint)
    (quantity uint)
    (dosage (string-ascii 50))
    (active-ingredient (string-ascii 100)))
  (let
    (
      (batch-id (+ (var-get batch-counter) u1))
      (manufacturer-info (map-get? manufacturers tx-sender))
    )
    (asserts! (is-some manufacturer-info) err-unauthorized)
    (asserts! (get is-active (unwrap-panic manufacturer-info)) err-unauthorized)
    (asserts! (> quantity u0) err-invalid-data)
    (asserts! (> expiration-date manufacture-date) err-invalid-data)
    (asserts! (> expiration-date stacks-block-height) err-expired)
    
    (map-set medicine-batches batch-id
      {
        batch-number: batch-number,
        medicine-name: medicine-name,
        manufacturer: tx-sender,
        manufacture-date: manufacture-date,
        expiration-date: expiration-date,
        quantity: quantity,
        dosage: dosage,
        active-ingredient: active-ingredient,
        created-at: stacks-block-height
      }
    )
    (var-set batch-counter batch-id)
    (ok batch-id)
  )
)

;; Register individual medicine unit
(define-public (register-medicine-unit (batch-id uint) (serial-number (string-ascii 50)))
  (let
    (
      (medicine-id (+ (var-get medicine-counter) u1))
      (batch-info (map-get? medicine-batches batch-id))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-eq (get manufacturer (unwrap-panic batch-info)) tx-sender) err-unauthorized)
    
    (map-set medicine-units medicine-id
      {
        batch-id: batch-id,
        serial-number: serial-number,
        current-owner: tx-sender,
        status: "manufactured",
        created-at: stacks-block-height
      }
    )
    (map-set medicine-event-counter medicine-id u0)
    (var-set medicine-counter medicine-id)
    (ok medicine-id)
  )
)

;; Authorize a distributor
(define-public (authorize-distributor (distributor principal) (name (string-ascii 100)) (license-number (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-distributors distributor
      {
        name: name,
        license-number: license-number,
        authorized-at: stacks-block-height,
        is-active: true
      }
    ))
  )
)

;; Transfer medicine ownership
(define-public (transfer-medicine (medicine-id uint) (new-owner principal) (location (string-ascii 100)))
  (let
    (
      (medicine-info (map-get? medicine-units medicine-id))
      (event-count (default-to u0 (map-get? medicine-event-counter medicine-id)))
      (new-event-id (+ event-count u1))
    )
    (asserts! (is-some medicine-info) err-not-found)
    (asserts! (is-eq (get current-owner (unwrap-panic medicine-info)) tx-sender) err-unauthorized)
    
    ;; Update medicine unit owner
    (map-set medicine-units medicine-id
      (merge (unwrap-panic medicine-info) { current-owner: new-owner, status: "in-transit" })
    )
    
    ;; Record supply chain event
    (map-set supply-chain-events
      { medicine-id: medicine-id, event-id: new-event-id }
      {
        from-owner: tx-sender,
        to-owner: new-owner,
        location: location,
        timestamp: stacks-block-height,
        event-type: "transfer"
      }
    )
    
    (map-set medicine-event-counter medicine-id new-event-id)
    (ok true)
  )
)

;; Confirm medicine receipt
(define-public (confirm-receipt (medicine-id uint) (location (string-ascii 100)))
  (let
    (
      (medicine-info (map-get? medicine-units medicine-id))
      (event-count (default-to u0 (map-get? medicine-event-counter medicine-id)))
      (new-event-id (+ event-count u1))
    )
    (asserts! (is-some medicine-info) err-not-found)
    (asserts! (is-eq (get current-owner (unwrap-panic medicine-info)) tx-sender) err-unauthorized)
    
    ;; Update status to received
    (map-set medicine-units medicine-id
      (merge (unwrap-panic medicine-info) { status: "received" })
    )
    
    ;; Record receipt event
    (map-set supply-chain-events
      { medicine-id: medicine-id, event-id: new-event-id }
      {
        from-owner: tx-sender,
        to-owner: tx-sender,
        location: location,
        timestamp: stacks-block-height,
        event-type: "receipt-confirmed"
      }
    )
    
    (map-set medicine-event-counter medicine-id new-event-id)
    (ok true)
  )
)

;; Read-only Functions

;; Get batch information
(define-read-only (get-batch-info (batch-id uint))
  (map-get? medicine-batches batch-id)
)

;; Get medicine unit information
(define-read-only (get-medicine-info (medicine-id uint))
  (map-get? medicine-units medicine-id)
)

;; Get manufacturer information
(define-read-only (get-manufacturer-info (manufacturer principal))
  (map-get? manufacturers manufacturer)
)

;; Get supply chain event
(define-read-only (get-supply-chain-event (medicine-id uint) (event-id uint))
  (map-get? supply-chain-events { medicine-id: medicine-id, event-id: event-id })
)

;; Get total event count for a medicine
(define-read-only (get-event-count (medicine-id uint))
  (default-to u0 (map-get? medicine-event-counter medicine-id))
)

;; Get distributor information
(define-read-only (get-distributor-info (distributor principal))
  (map-get? authorized-distributors distributor)
)

;; Get current batch counter
(define-read-only (get-batch-counter)
  (ok (var-get batch-counter))
)

;; Get current medicine counter
(define-read-only (get-medicine-counter)
  (ok (var-get medicine-counter))
)

;; Check if manufacturer is registered and active
(define-read-only (is-manufacturer-active (manufacturer principal))
  (match (map-get? manufacturers manufacturer)
    manufacturer-data (ok (get is-active manufacturer-data))
    (ok false)
  )
)

;; Check if distributor is authorized
(define-read-only (is-distributor-authorized (distributor principal))
  (match (map-get? authorized-distributors distributor)
    distributor-data (ok (get is-active distributor-data))
    (ok false)
  )
)


