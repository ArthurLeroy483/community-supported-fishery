;; Fishing Vessel and Catch Registry Contract
;; Manages fishing vessel credentials, catch reporting, sustainability certifications,
;; and quota compliance with integration to marine conservation databases

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-quota-exceeded (err u105))
(define-constant err-vessel-inactive (err u106))

;; Data Variables
(define-data-var vessel-id-nonce uint u0)
(define-data-var catch-id-nonce uint u0)

;; Data Maps

;; Vessel Registry
(define-map vessels
  { vessel-id: uint }
  {
    owner: principal,
    vessel-name: (string-ascii 100),
    registration-number: (string-ascii 50),
    vessel-type: (string-ascii 50),
    capacity: uint,
    certification-level: (string-ascii 20),
    is-active: bool,
    registered-at: uint,
    last-inspection: uint
  }
)

;; Catch Reports
(define-map catch-reports
  { catch-id: uint }
  {
    vessel-id: uint,
    reporter: principal,
    fish-species: (string-ascii 50),
    quantity: uint,
    weight-kg: uint,
    catch-location: (string-ascii 100),
    fishing-method: (string-ascii 50),
    catch-date: uint,
    reported-at: uint,
    quality-grade: (string-ascii 20),
    storage-temp: int,
    verified: bool
  }
)

;; Sustainability Certifications
(define-map certifications
  { vessel-id: uint, cert-type: (string-ascii 50) }
  {
    issued-by: (string-ascii 100),
    issue-date: uint,
    expiry-date: uint,
    is-valid: bool,
    certification-id: (string-ascii 100)
  }
)

;; Quota Tracking
(define-map vessel-quotas
  { vessel-id: uint, species: (string-ascii 50) }
  {
    allocated-quota: uint,
    used-quota: uint,
    quota-period-start: uint,
    quota-period-end: uint
  }
)

;; Storage Conditions
(define-map storage-conditions
  { catch-id: uint }
  {
    initial-temp: int,
    current-temp: int,
    storage-location: (string-ascii 100),
    last-updated: uint,
    meets-standards: bool
  }
)

;; Vessel Owner Mapping
(define-map vessel-owners
  { owner: principal }
  { vessel-count: uint }
)

;; Read-only functions

(define-read-only (get-vessel (vessel-id uint))
  (map-get? vessels { vessel-id: vessel-id })
)

(define-read-only (get-catch-report (catch-id uint))
  (map-get? catch-reports { catch-id: catch-id })
)

(define-read-only (get-certification (vessel-id uint) (cert-type (string-ascii 50)))
  (map-get? certifications { vessel-id: vessel-id, cert-type: cert-type })
)

(define-read-only (get-quota (vessel-id uint) (species (string-ascii 50)))
  (map-get? vessel-quotas { vessel-id: vessel-id, species: species })
)

(define-read-only (get-storage-conditions (catch-id uint))
  (map-get? storage-conditions { catch-id: catch-id })
)

(define-read-only (get-vessel-count (owner principal))
  (default-to { vessel-count: u0 } (map-get? vessel-owners { owner: owner }))
)

(define-read-only (check-quota-available (vessel-id uint) (species (string-ascii 50)) (requested-amount uint))
  (match (map-get? vessel-quotas { vessel-id: vessel-id, species: species })
    quota-data
      (let ((remaining (- (get allocated-quota quota-data) (get used-quota quota-data))))
        (ok (<= requested-amount remaining))
      )
    (ok false)
  )
)

;; Public functions

;; Register new vessel
(define-public (register-vessel
  (vessel-name (string-ascii 100))
  (registration-number (string-ascii 50))
  (vessel-type (string-ascii 50))
  (capacity uint)
  (certification-level (string-ascii 20)))
  (let
    (
      (new-vessel-id (+ (var-get vessel-id-nonce) u1))
      (owner-data (default-to { vessel-count: u0 } (map-get? vessel-owners { owner: tx-sender })))
    )
    (asserts! (> capacity u0) err-invalid-data)
    (map-set vessels
      { vessel-id: new-vessel-id }
      {
        owner: tx-sender,
        vessel-name: vessel-name,
        registration-number: registration-number,
        vessel-type: vessel-type,
        capacity: capacity,
        certification-level: certification-level,
        is-active: true,
        registered-at: stacks-block-height,
        last-inspection: stacks-block-height
      }
    )
    (map-set vessel-owners
      { owner: tx-sender }
      { vessel-count: (+ (get vessel-count owner-data) u1) }
    )
    (var-set vessel-id-nonce new-vessel-id)
    (ok new-vessel-id)
  )
)

;; Submit catch report
(define-public (submit-catch-report
  (vessel-id uint)
  (fish-species (string-ascii 50))
  (quantity uint)
  (weight-kg uint)
  (catch-location (string-ascii 100))
  (fishing-method (string-ascii 50))
  (quality-grade (string-ascii 20))
  (storage-temp int))
  (let
    (
      (vessel-data (unwrap! (map-get? vessels { vessel-id: vessel-id }) err-not-found))
      (new-catch-id (+ (var-get catch-id-nonce) u1))
      (quota-check (unwrap! (check-quota-available vessel-id fish-species weight-kg) err-invalid-data))
    )
    (asserts! (is-eq (get owner vessel-data) tx-sender) err-unauthorized)
    (asserts! (get is-active vessel-data) err-vessel-inactive)
    (asserts! (and (> quantity u0) (> weight-kg u0)) err-invalid-data)
    (asserts! quota-check err-quota-exceeded)
    
    (map-set catch-reports
      { catch-id: new-catch-id }
      {
        vessel-id: vessel-id,
        reporter: tx-sender,
        fish-species: fish-species,
        quantity: quantity,
        weight-kg: weight-kg,
        catch-location: catch-location,
        fishing-method: fishing-method,
        catch-date: stacks-block-height,
        reported-at: stacks-block-height,
        quality-grade: quality-grade,
        storage-temp: storage-temp,
        verified: false
      }
    )
    
    (map-set storage-conditions
      { catch-id: new-catch-id }
      {
        initial-temp: storage-temp,
        current-temp: storage-temp,
        storage-location: catch-location,
        last-updated: stacks-block-height,
        meets-standards: true
      }
    )
    
    ;; Update quota usage
    (match (map-get? vessel-quotas { vessel-id: vessel-id, species: fish-species })
      quota-data
        (map-set vessel-quotas
          { vessel-id: vessel-id, species: fish-species }
          (merge quota-data { used-quota: (+ (get used-quota quota-data) weight-kg) })
        )
      true
    )
    
    (var-set catch-id-nonce new-catch-id)
    (ok new-catch-id)
  )
)

;; Add certification to vessel
(define-public (add-certification
  (vessel-id uint)
  (cert-type (string-ascii 50))
  (issued-by (string-ascii 100))
  (expiry-date uint)
  (certification-id (string-ascii 100)))
  (let
    (
      (vessel-data (unwrap! (map-get? vessels { vessel-id: vessel-id }) err-not-found))
    )
    (asserts! (is-eq (get owner vessel-data) tx-sender) err-unauthorized)
    (asserts! (> expiry-date stacks-block-height) err-invalid-data)
    
    (ok (map-set certifications
      { vessel-id: vessel-id, cert-type: cert-type }
      {
        issued-by: issued-by,
        issue-date: stacks-block-height,
        expiry-date: expiry-date,
        is-valid: true,
        certification-id: certification-id
      }
    ))
  )
)

;; Set quota for vessel and species
(define-public (set-vessel-quota
  (vessel-id uint)
  (species (string-ascii 50))
  (allocated-quota uint)
  (period-end uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? vessels { vessel-id: vessel-id })) err-not-found)
    (asserts! (> period-end stacks-block-height) err-invalid-data)
    
    (ok (map-set vessel-quotas
      { vessel-id: vessel-id, species: species }
      {
        allocated-quota: allocated-quota,
        used-quota: u0,
        quota-period-start: stacks-block-height,
        quota-period-end: period-end
      }
    ))
  )
)

;; Update storage conditions
(define-public (update-storage-conditions
  (catch-id uint)
  (current-temp int)
  (storage-location (string-ascii 100))
  (meets-standards bool))
  (let
    (
      (catch-data (unwrap! (map-get? catch-reports { catch-id: catch-id }) err-not-found))
      (storage-data (unwrap! (map-get? storage-conditions { catch-id: catch-id }) err-not-found))
    )
    (asserts! (is-eq (get reporter catch-data) tx-sender) err-unauthorized)
    
    (ok (map-set storage-conditions
      { catch-id: catch-id }
      (merge storage-data
        {
          current-temp: current-temp,
          storage-location: storage-location,
          last-updated: stacks-block-height,
          meets-standards: meets-standards
        }
      )
    ))
  )
)

;; Verify catch report (admin function)
(define-public (verify-catch-report (catch-id uint))
  (let
    (
      (catch-data (unwrap! (map-get? catch-reports { catch-id: catch-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (ok (map-set catch-reports
      { catch-id: catch-id }
      (merge catch-data { verified: true })
    ))
  )
)

;; Update vessel status
(define-public (update-vessel-status (vessel-id uint) (is-active bool))
  (let
    (
      (vessel-data (unwrap! (map-get? vessels { vessel-id: vessel-id }) err-not-found))
    )
    (asserts! (is-eq (get owner vessel-data) tx-sender) err-unauthorized)
    
    (ok (map-set vessels
      { vessel-id: vessel-id }
      (merge vessel-data { is-active: is-active })
    ))
  )
)

;; Update vessel inspection date
(define-public (update-inspection (vessel-id uint))
  (let
    (
      (vessel-data (unwrap! (map-get? vessels { vessel-id: vessel-id }) err-not-found))
    )
    (asserts! (or (is-eq (get owner vessel-data) tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
    
    (ok (map-set vessels
      { vessel-id: vessel-id }
      (merge vessel-data { last-inspection: stacks-block-height })
    ))
  )
)

;; title: fishing-vessel-and-catch-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

