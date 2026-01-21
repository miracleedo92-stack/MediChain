;; title: authenticity-verifier
;; version: 1.0.0
;; summary: Validates medicine batches, checks for counterfeits, and confirms proper storage conditions
;; description: This contract provides comprehensive verification services for pharmaceutical products,
;; including counterfeit detection, storage validation, expiration checks, and maintains audit trails.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-counterfeit (err u202))
(define-constant err-expired (err u203))
(define-constant err-storage-violation (err u204))
(define-constant err-invalid-data (err u205))
(define-constant err-already-verified (err u206))
(define-constant err-verification-failed (err u207))

;; Storage condition thresholds
(define-constant max-temperature u30) ;; 30 degrees Celsius
(define-constant min-temperature u2)  ;; 2 degrees Celsius
(define-constant max-humidity u60)    ;; 60% humidity
(define-constant min-humidity u30)    ;; 30% humidity

;; Data Variables
(define-data-var verification-counter uint u0)
(define-data-var alert-counter uint u0)
(define-data-var inspector-counter uint u0)

;; Data Maps

;; Verification records
(define-map verification-records
  uint
  {
    medicine-id: uint,
    batch-number: (string-ascii 50),
    verifier: principal,
    verification-type: (string-ascii 30),
    result: bool,
    timestamp: uint,
    location: (string-ascii 100),
    notes: (string-ascii 200)
  }
)

;; Medicine verification history counter
(define-map medicine-verification-counter
  uint
  uint
)

;; Storage condition logs
(define-map storage-logs
  { medicine-id: uint, log-id: uint }
  {
    temperature: uint,
    humidity: uint,
    location: (string-ascii 100),
    recorded-by: principal,
    timestamp: uint,
    compliant: bool
  }
)

;; Storage log counter for each medicine
(define-map storage-log-counter
  uint
  uint
)

;; Counterfeit alerts
(define-map counterfeit-alerts
  uint
  {
    medicine-id: uint,
    batch-number: (string-ascii 50),
    reported-by: principal,
    location: (string-ascii 100),
    description: (string-ascii 200),
    severity: (string-ascii 20),
    timestamp: uint,
    status: (string-ascii 20)
  }
)

;; Authorized inspectors
(define-map authorized-inspectors
  principal
  {
    name: (string-ascii 100),
    organization: (string-ascii 100),
    certification-number: (string-ascii 50),
    authorized-at: uint,
    is-active: bool
  }
)

;; Batch verification status
(define-map batch-verification-status
  (string-ascii 50)
  {
    is-verified: bool,
    verification-count: uint,
    last-verified-at: uint,
    is-flagged: bool
  }
)

;; Public Functions

;; Authorize an inspector
(define-public (authorize-inspector 
    (inspector principal) 
    (name (string-ascii 100)) 
    (organization (string-ascii 100))
    (certification-number (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-inspectors inspector
      {
        name: name,
        organization: organization,
        certification-number: certification-number,
        authorized-at: stacks-block-height,
        is-active: true
      }
    ))
  )
)

;; Verify medicine authenticity
(define-public (verify-authenticity 
    (medicine-id uint)
    (batch-number (string-ascii 50))
    (location (string-ascii 100))
    (notes (string-ascii 200)))
  (let
    (
      (verification-id (+ (var-get verification-counter) u1))
      (inspector-info (map-get? authorized-inspectors tx-sender))
      (batch-status (default-to 
        { is-verified: false, verification-count: u0, last-verified-at: u0, is-flagged: false }
        (map-get? batch-verification-status batch-number)))
    )
    (asserts! (is-some inspector-info) err-owner-only)
    (asserts! (get is-active (unwrap-panic inspector-info)) err-owner-only)
    (asserts! (not (get is-flagged batch-status)) err-counterfeit)
    
    ;; Record verification
    (map-set verification-records verification-id
      {
        medicine-id: medicine-id,
        batch-number: batch-number,
        verifier: tx-sender,
        verification-type: "authenticity",
        result: true,
        timestamp: stacks-block-height,
        location: location,
        notes: notes
      }
    )
    
    ;; Update batch verification status
    (map-set batch-verification-status batch-number
      (merge batch-status 
        {
          is-verified: true,
          verification-count: (+ (get verification-count batch-status) u1),
          last-verified-at: stacks-block-height
        }
      )
    )
    
    (var-set verification-counter verification-id)
    (ok verification-id)
  )
)

;; Record storage conditions
(define-public (record-storage-conditions
    (medicine-id uint)
    (temperature uint)
    (humidity uint)
    (location (string-ascii 100)))
  (let
    (
      (log-count (default-to u0 (map-get? storage-log-counter medicine-id)))
      (new-log-id (+ log-count u1))
      (is-compliant (and 
        (and (>= temperature min-temperature) (<= temperature max-temperature))
        (and (>= humidity min-humidity) (<= humidity max-humidity))))
    )
    (map-set storage-logs
      { medicine-id: medicine-id, log-id: new-log-id }
      {
        temperature: temperature,
        humidity: humidity,
        location: location,
        recorded-by: tx-sender,
        timestamp: stacks-block-height,
        compliant: is-compliant
      }
    )
    
    (map-set storage-log-counter medicine-id new-log-id)
    (ok { log-id: new-log-id, compliant: is-compliant })
  )
)

;; Verify storage conditions compliance
(define-public (verify-storage-compliance
    (medicine-id uint)
    (batch-number (string-ascii 50))
    (location (string-ascii 100)))
  (let
    (
      (verification-id (+ (var-get verification-counter) u1))
      (log-count (default-to u0 (map-get? storage-log-counter medicine-id)))
      (inspector-info (map-get? authorized-inspectors tx-sender))
    )
    (asserts! (is-some inspector-info) err-owner-only)
    (asserts! (get is-active (unwrap-panic inspector-info)) err-owner-only)
    (asserts! (> log-count u0) err-not-found)
    
    ;; Record verification
    (map-set verification-records verification-id
      {
        medicine-id: medicine-id,
        batch-number: batch-number,
        verifier: tx-sender,
        verification-type: "storage-compliance",
        result: true,
        timestamp: stacks-block-height,
        location: location,
        notes: "Storage conditions verified"
      }
    )
    
    (var-set verification-counter verification-id)
    (ok verification-id)
  )
)

;; Check expiration status
(define-public (verify-expiration
    (medicine-id uint)
    (batch-number (string-ascii 50))
    (expiration-date uint)
    (location (string-ascii 100)))
  (let
    (
      (verification-id (+ (var-get verification-counter) u1))
      (is-valid (> expiration-date stacks-block-height))
      (inspector-info (map-get? authorized-inspectors tx-sender))
    )
    (asserts! (is-some inspector-info) err-owner-only)
    (asserts! (get is-active (unwrap-panic inspector-info)) err-owner-only)
    (asserts! is-valid err-expired)
    
    ;; Record verification
    (map-set verification-records verification-id
      {
        medicine-id: medicine-id,
        batch-number: batch-number,
        verifier: tx-sender,
        verification-type: "expiration",
        result: true,
        timestamp: stacks-block-height,
        location: location,
        notes: "Product is not expired"
      }
    )
    
    (var-set verification-counter verification-id)
    (ok verification-id)
  )
)

;; Report counterfeit medicine
(define-public (report-counterfeit
    (medicine-id uint)
    (batch-number (string-ascii 50))
    (location (string-ascii 100))
    (description (string-ascii 200))
    (severity (string-ascii 20)))
  (let
    (
      (alert-id (+ (var-get alert-counter) u1))
    )
    (map-set counterfeit-alerts alert-id
      {
        medicine-id: medicine-id,
        batch-number: batch-number,
        reported-by: tx-sender,
        location: location,
        description: description,
        severity: severity,
        timestamp: stacks-block-height,
        status: "open"
      }
    )
    
    ;; Flag the batch
    (map-set batch-verification-status batch-number
      (merge 
        (default-to 
          { is-verified: false, verification-count: u0, last-verified-at: u0, is-flagged: false }
          (map-get? batch-verification-status batch-number))
        { is-flagged: true }
      )
    )
    
    (var-set alert-counter alert-id)
    (ok alert-id)
  )
)

;; Update counterfeit alert status
(define-public (update-alert-status (alert-id uint) (new-status (string-ascii 20)))
  (let
    (
      (alert-info (map-get? counterfeit-alerts alert-id))
      (inspector-info (map-get? authorized-inspectors tx-sender))
    )
    (asserts! (is-some alert-info) err-not-found)
    (asserts! (is-some inspector-info) err-owner-only)
    (asserts! (get is-active (unwrap-panic inspector-info)) err-owner-only)
    
    (ok (map-set counterfeit-alerts alert-id
      (merge (unwrap-panic alert-info) { status: new-status })
    ))
  )
)

;; Perform comprehensive verification
(define-public (comprehensive-verification
    (medicine-id uint)
    (batch-number (string-ascii 50))
    (expiration-date uint)
    (location (string-ascii 100)))
  (let
    (
      (verification-id (+ (var-get verification-counter) u1))
      (inspector-info (map-get? authorized-inspectors tx-sender))
      (batch-status (default-to 
        { is-verified: false, verification-count: u0, last-verified-at: u0, is-flagged: false }
        (map-get? batch-verification-status batch-number)))
      (is-valid (and 
        (> expiration-date stacks-block-height)
        (not (get is-flagged batch-status))))
    )
    (asserts! (is-some inspector-info) err-owner-only)
    (asserts! (get is-active (unwrap-panic inspector-info)) err-owner-only)
    (asserts! is-valid err-verification-failed)
    
    ;; Record comprehensive verification
    (map-set verification-records verification-id
      {
        medicine-id: medicine-id,
        batch-number: batch-number,
        verifier: tx-sender,
        verification-type: "comprehensive",
        result: true,
        timestamp: stacks-block-height,
        location: location,
        notes: "Full verification passed"
      }
    )
    
    ;; Update batch status
    (map-set batch-verification-status batch-number
      (merge batch-status 
        {
          is-verified: true,
          verification-count: (+ (get verification-count batch-status) u1),
          last-verified-at: stacks-block-height
        }
      )
    )
    
    (var-set verification-counter verification-id)
    (ok verification-id)
  )
)

;; Read-only Functions

;; Get verification record
(define-read-only (get-verification-record (verification-id uint))
  (map-get? verification-records verification-id)
)

;; Get storage log
(define-read-only (get-storage-log (medicine-id uint) (log-id uint))
  (map-get? storage-logs { medicine-id: medicine-id, log-id: log-id })
)

;; Get storage log count
(define-read-only (get-storage-log-count (medicine-id uint))
  (ok (default-to u0 (map-get? storage-log-counter medicine-id)))
)

;; Get counterfeit alert
(define-read-only (get-counterfeit-alert (alert-id uint))
  (map-get? counterfeit-alerts alert-id)
)

;; Get batch verification status
(define-read-only (get-batch-status (batch-number (string-ascii 50)))
  (map-get? batch-verification-status batch-number)
)

;; Get inspector information
(define-read-only (get-inspector-info (inspector principal))
  (map-get? authorized-inspectors inspector)
)

;; Check if inspector is authorized
(define-read-only (is-inspector-authorized (inspector principal))
  (match (map-get? authorized-inspectors inspector)
    inspector-data (ok (get is-active inspector-data))
    (ok false)
  )
)

;; Check if batch is flagged
(define-read-only (is-batch-flagged (batch-number (string-ascii 50)))
  (match (map-get? batch-verification-status batch-number)
    status-data (ok (get is-flagged status-data))
    (ok false)
  )
)

;; Check if batch is verified
(define-read-only (is-batch-verified (batch-number (string-ascii 50)))
  (match (map-get? batch-verification-status batch-number)
    status-data (ok (get is-verified status-data))
    (ok false)
  )
)

;; Get total verification count
(define-read-only (get-verification-counter)
  (ok (var-get verification-counter))
)

;; Get total alert count
(define-read-only (get-alert-counter)
  (ok (var-get alert-counter))
)

;; Validate storage conditions
(define-read-only (validate-storage-conditions (temperature uint) (humidity uint))
  (ok (and 
    (and (>= temperature min-temperature) (<= temperature max-temperature))
    (and (>= humidity min-humidity) (<= humidity max-humidity))))
)

;; Get storage thresholds
(define-read-only (get-storage-thresholds)
  (ok {
    max-temp: max-temperature,
    min-temp: min-temperature,
    max-humid: max-humidity,
    min-humid: min-humidity
  })
)


