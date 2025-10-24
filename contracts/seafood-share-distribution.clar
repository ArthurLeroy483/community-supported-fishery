;; Seafood Share Distribution Contract
;; Allocates seasonal catch shares among community members based on preferences,
;; dietary restrictions, and subscription levels with flexible delivery scheduling

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-data (err u204))
(define-constant err-insufficient-credits (err u205))
(define-constant err-allocation-failed (err u206))
(define-constant err-subscription-inactive (err u207))

;; Subscription levels
(define-constant subscription-basic u1)
(define-constant subscription-standard u2)
(define-constant subscription-premium u3)

;; Data Variables
(define-data-var member-id-nonce uint u0)
(define-data-var share-id-nonce uint u0)
(define-data-var delivery-id-nonce uint u0)

;; Data Maps

;; Member Registry
(define-map members
  { member-id: uint }
  {
    owner: principal,
    member-name: (string-ascii 100),
    subscription-level: uint,
    is-active: bool,
    joined-at: uint,
    credits: uint,
    total-shares-received: uint
  }
)

;; Member Preferences
(define-map member-preferences
  { member-id: uint }
  {
    preferred-species: (list 10 (string-ascii 50)),
    excluded-species: (list 10 (string-ascii 50)),
    delivery-frequency: (string-ascii 20),
    preferred-delivery-day: (string-ascii 20),
    max-share-weight: uint,
    preparation-preference: (string-ascii 50)
  }
)

;; Allergen Information
(define-map member-allergens
  { member-id: uint }
  {
    allergens: (list 10 (string-ascii 50)),
    special-notes: (string-ascii 200)
  }
)

;; Share Allocations
(define-map share-allocations
  { share-id: uint }
  {
    member-id: uint,
    fish-species: (string-ascii 50),
    allocated-weight: uint,
    allocated-at: uint,
    status: (string-ascii 20),
    quality-grade: (string-ascii 20),
    estimated-value: uint
  }
)

;; Delivery Schedule
(define-map deliveries
  { delivery-id: uint }
  {
    share-id: uint,
    member-id: uint,
    scheduled-date: uint,
    delivery-location: (string-ascii 100),
    delivery-status: (string-ascii 20),
    delivered-at: uint,
    delivery-notes: (string-ascii 200)
  }
)

;; Surplus Handling
(define-map surplus-inventory
  { species: (string-ascii 50) }
  {
    available-weight: uint,
    quality-grade: (string-ascii 20),
    added-at: uint,
    restaurant-allocated: uint
  }
)

;; Member Principal Mapping
(define-map member-principals
  { owner: principal }
  { member-id: uint }
)

;; Seasonal Statistics
(define-map season-stats
  { season-id: uint }
  {
    total-members: uint,
    total-shares-allocated: uint,
    total-weight-distributed: uint,
    surplus-redistributed: uint
  }
)

;; Read-only functions

(define-read-only (get-member (member-id uint))
  (map-get? members { member-id: member-id })
)

(define-read-only (get-member-by-principal (owner principal))
  (match (map-get? member-principals { owner: owner })
    mapping (map-get? members { member-id: (get member-id mapping) })
    none
  )
)

(define-read-only (get-member-preferences (member-id uint))
  (map-get? member-preferences { member-id: member-id })
)

(define-read-only (get-member-allergens (member-id uint))
  (map-get? member-allergens { member-id: member-id })
)

(define-read-only (get-share-allocation (share-id uint))
  (map-get? share-allocations { share-id: share-id })
)

(define-read-only (get-delivery (delivery-id uint))
  (map-get? deliveries { delivery-id: delivery-id })
)

(define-read-only (get-surplus-inventory (species (string-ascii 50)))
  (map-get? surplus-inventory { species: species })
)

(define-read-only (get-member-credits (member-id uint))
  (match (map-get? members { member-id: member-id })
    member-data (ok (get credits member-data))
    err-not-found
  )
)

;; Public functions

;; Register new member
(define-public (register-member
  (member-name (string-ascii 100))
  (subscription-level uint))
  (let
    (
      (new-member-id (+ (var-get member-id-nonce) u1))
    )
    (asserts! (is-none (map-get? member-principals { owner: tx-sender })) err-already-exists)
    (asserts! (or (is-eq subscription-level subscription-basic)
                  (or (is-eq subscription-level subscription-standard)
                      (is-eq subscription-level subscription-premium))) err-invalid-data)
    
    (map-set members
      { member-id: new-member-id }
      {
        owner: tx-sender,
        member-name: member-name,
        subscription-level: subscription-level,
        is-active: true,
        joined-at: stacks-block-height,
        credits: u0,
        total-shares-received: u0
      }
    )
    
    (map-set member-principals
      { owner: tx-sender }
      { member-id: new-member-id }
    )
    
    (var-set member-id-nonce new-member-id)
    (ok new-member-id)
  )
)

;; Set member preferences
(define-public (set-preferences
  (member-id uint)
  (preferred-species (list 10 (string-ascii 50)))
  (excluded-species (list 10 (string-ascii 50)))
  (delivery-frequency (string-ascii 20))
  (preferred-delivery-day (string-ascii 20))
  (max-share-weight uint)
  (preparation-preference (string-ascii 50)))
  (let
    (
      (member-data (unwrap! (map-get? members { member-id: member-id }) err-not-found))
    )
    (asserts! (is-eq (get owner member-data) tx-sender) err-unauthorized)
    (asserts! (> max-share-weight u0) err-invalid-data)
    
    (ok (map-set member-preferences
      { member-id: member-id }
      {
        preferred-species: preferred-species,
        excluded-species: excluded-species,
        delivery-frequency: delivery-frequency,
        preferred-delivery-day: preferred-delivery-day,
        max-share-weight: max-share-weight,
        preparation-preference: preparation-preference
      }
    ))
  )
)

;; Set allergen information
(define-public (set-allergens
  (member-id uint)
  (allergens (list 10 (string-ascii 50)))
  (special-notes (string-ascii 200)))
  (let
    (
      (member-data (unwrap! (map-get? members { member-id: member-id }) err-not-found))
    )
    (asserts! (is-eq (get owner member-data) tx-sender) err-unauthorized)
    
    (ok (map-set member-allergens
      { member-id: member-id }
      {
        allergens: allergens,
        special-notes: special-notes
      }
    ))
  )
)

;; Allocate share to member
(define-public (allocate-share
  (member-id uint)
  (fish-species (string-ascii 50))
  (allocated-weight uint)
  (quality-grade (string-ascii 20))
  (estimated-value uint))
  (let
    (
      (member-data (unwrap! (map-get? members { member-id: member-id }) err-not-found))
      (new-share-id (+ (var-get share-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-active member-data) err-subscription-inactive)
    (asserts! (> allocated-weight u0) err-invalid-data)
    
    (map-set share-allocations
      { share-id: new-share-id }
      {
        member-id: member-id,
        fish-species: fish-species,
        allocated-weight: allocated-weight,
        allocated-at: stacks-block-height,
        status: "pending",
        quality-grade: quality-grade,
        estimated-value: estimated-value
      }
    )
    
    (map-set members
      { member-id: member-id }
      (merge member-data
        { total-shares-received: (+ (get total-shares-received member-data) u1) }
      )
    )
    
    (var-set share-id-nonce new-share-id)
    (ok new-share-id)
  )
)

;; Schedule delivery
(define-public (schedule-delivery
  (share-id uint)
  (scheduled-date uint)
  (delivery-location (string-ascii 100)))
  (let
    (
      (share-data (unwrap! (map-get? share-allocations { share-id: share-id }) err-not-found))
      (member-data (unwrap! (map-get? members { member-id: (get member-id share-data) }) err-not-found))
      (new-delivery-id (+ (var-get delivery-id-nonce) u1))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-eq (get owner member-data) tx-sender)) err-unauthorized)
    (asserts! (> scheduled-date stacks-block-height) err-invalid-data)
    
    (map-set deliveries
      { delivery-id: new-delivery-id }
      {
        share-id: share-id,
        member-id: (get member-id share-data),
        scheduled-date: scheduled-date,
        delivery-location: delivery-location,
        delivery-status: "scheduled",
        delivered-at: u0,
        delivery-notes: ""
      }
    )
    
    (map-set share-allocations
      { share-id: share-id }
      (merge share-data { status: "scheduled" })
    )
    
    (var-set delivery-id-nonce new-delivery-id)
    (ok new-delivery-id)
  )
)

;; Complete delivery
(define-public (complete-delivery
  (delivery-id uint)
  (delivery-notes (string-ascii 200)))
  (let
    (
      (delivery-data (unwrap! (map-get? deliveries { delivery-id: delivery-id }) err-not-found))
      (share-data (unwrap! (map-get? share-allocations { share-id: (get share-id delivery-data) }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set deliveries
      { delivery-id: delivery-id }
      (merge delivery-data
        {
          delivery-status: "completed",
          delivered-at: stacks-block-height,
          delivery-notes: delivery-notes
        }
      )
    )
    
    (ok (map-set share-allocations
      { share-id: (get share-id delivery-data) }
      (merge share-data { status: "delivered" })
    ))
  )
)

;; Add member credits
(define-public (add-credits (member-id uint) (amount uint))
  (let
    (
      (member-data (unwrap! (map-get? members { member-id: member-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-data)
    
    (ok (map-set members
      { member-id: member-id }
      (merge member-data
        { credits: (+ (get credits member-data) amount) }
      )
    ))
  )
)

;; Use member credits
(define-public (use-credits (member-id uint) (amount uint))
  (let
    (
      (member-data (unwrap! (map-get? members { member-id: member-id }) err-not-found))
    )
    (asserts! (is-eq (get owner member-data) tx-sender) err-unauthorized)
    (asserts! (>= (get credits member-data) amount) err-insufficient-credits)
    
    (ok (map-set members
      { member-id: member-id }
      (merge member-data
        { credits: (- (get credits member-data) amount) }
      )
    ))
  )
)

;; Add surplus to inventory
(define-public (add-surplus
  (species (string-ascii 50))
  (weight uint)
  (quality-grade (string-ascii 20)))
  (let
    (
      (existing-surplus (default-to
        { available-weight: u0, quality-grade: "", added-at: u0, restaurant-allocated: u0 }
        (map-get? surplus-inventory { species: species })
      ))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> weight u0) err-invalid-data)
    
    (ok (map-set surplus-inventory
      { species: species }
      {
        available-weight: (+ (get available-weight existing-surplus) weight),
        quality-grade: quality-grade,
        added-at: stacks-block-height,
        restaurant-allocated: (get restaurant-allocated existing-surplus)
      }
    ))
  )
)

;; Allocate surplus to restaurant
(define-public (allocate-surplus-to-restaurant
  (species (string-ascii 50))
  (weight uint))
  (let
    (
      (surplus-data (unwrap! (map-get? surplus-inventory { species: species }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= weight (get available-weight surplus-data)) err-invalid-data)
    
    (ok (map-set surplus-inventory
      { species: species }
      (merge surplus-data
        {
          available-weight: (- (get available-weight surplus-data) weight),
          restaurant-allocated: (+ (get restaurant-allocated surplus-data) weight)
        }
      )
    ))
  )
)

;; Update subscription level
(define-public (update-subscription (member-id uint) (new-level uint))
  (let
    (
      (member-data (unwrap! (map-get? members { member-id: member-id }) err-not-found))
    )
    (asserts! (is-eq (get owner member-data) tx-sender) err-unauthorized)
    (asserts! (or (is-eq new-level subscription-basic)
                  (or (is-eq new-level subscription-standard)
                      (is-eq new-level subscription-premium))) err-invalid-data)
    
    (ok (map-set members
      { member-id: member-id }
      (merge member-data { subscription-level: new-level })
    ))
  )
)

;; Update member status
(define-public (update-member-status (member-id uint) (is-active bool))
  (let
    (
      (member-data (unwrap! (map-get? members { member-id: member-id }) err-not-found))
    )
    (asserts! (is-eq (get owner member-data) tx-sender) err-unauthorized)
    
    (ok (map-set members
      { member-id: member-id }
      (merge member-data { is-active: is-active })
    ))
  )
)

;; title: seafood-share-distribution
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

