;; Vehicle Registration Verification System
;; A decentralized platform for managing vehicle registrations and ownership records

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-ALREADY-REGISTERED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-UNAUTHORIZED (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-EXPIRED (err u104))
(define-constant ERR-TRANSFER-FAILED (err u105))

;; Registration status constants
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-SUSPENDED "suspended")
(define-constant STATUS-EXPIRED "expired")
(define-constant STATUS-REVOKED "revoked")

;; Data Variables
(define-data-var total-registrations uint u0)

;; Data Maps

;; Main vehicle registry mapping VIN to vehicle information
(define-map vehicle-registry
  { vin: (string-ascii 17) }
  {
    make: (string-ascii 50),
    model: (string-ascii 50),
    year: uint,
    color: (string-ascii 30),
    owner: principal,
    registration-date: uint,
    expiration-date: uint,
    status: (string-ascii 20),
    last-updated: uint
  }
)

;; Ownership history tracking
(define-map ownership-history
  { vin: (string-ascii 17), index: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transfer-date: uint,
    block-height: uint
  }
)

;; Registration event log
(define-map registration-events
  { vin: (string-ascii 17), event-index: uint }
  {
    event-type: (string-ascii 50),
    event-date: uint,
    performed-by: principal,
    details: (string-ascii 200)
  }
)

;; Counter for ownership transfers per vehicle
(define-map ownership-transfer-count
  { vin: (string-ascii 17) }
  { count: uint }
)

;; Counter for events per vehicle
(define-map event-count
  { vin: (string-ascii 17) }
  { count: uint }
)

;; Vehicle owner lookup for quick queries
(define-map owner-vehicles
  { owner: principal, vin: (string-ascii 17) }
  { active: bool }
)

;; Private Functions

;; Validate VIN format (17 characters)
(define-private (is-valid-vin (vin (string-ascii 17)))
  (is-eq (len vin) u17)
)

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Get current ownership transfer count for a vehicle
(define-private (get-transfer-count (vin (string-ascii 17)))
  (default-to u0
    (get count (map-get? ownership-transfer-count { vin: vin }))
  )
)

;; Get current event count for a vehicle
(define-private (get-event-count-internal (vin (string-ascii 17)))
  (default-to u0
    (get count (map-get? event-count { vin: vin }))
  )
)

;; Increment transfer count
(define-private (increment-transfer-count (vin (string-ascii 17)))
  (let
    (
      (current-count (get-transfer-count vin))
    )
    (map-set ownership-transfer-count
      { vin: vin }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Increment event count
(define-private (increment-event-count (vin (string-ascii 17)))
  (let
    (
      (current-count (get-event-count-internal vin))
    )
    (map-set event-count
      { vin: vin }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Public Functions

;; Register a new vehicle
(define-public (register-vehicle
    (vin (string-ascii 17))
    (make (string-ascii 50))
    (model (string-ascii 50))
    (year uint)
    (color (string-ascii 30))
    (expiration-date uint)
  )
  (let
    (
      (current-time stacks-block-height)
    )
    ;; Validate VIN format
    (asserts! (is-valid-vin vin) ERR-INVALID-STATUS)
    
    ;; Check if vehicle is already registered
    (asserts! (is-none (map-get? vehicle-registry { vin: vin })) ERR-ALREADY-REGISTERED)
    
    ;; Register the vehicle
    (map-set vehicle-registry
      { vin: vin }
      {
        make: make,
        model: model,
        year: year,
        color: color,
        owner: tx-sender,
        registration-date: current-time,
        expiration-date: expiration-date,
        status: STATUS-ACTIVE,
        last-updated: current-time
      }
    )
    
    ;; Initialize counters
    (map-set ownership-transfer-count { vin: vin } { count: u0 })
    (map-set event-count { vin: vin } { count: u0 })
    
    ;; Mark vehicle as active for owner
    (map-set owner-vehicles
      { owner: tx-sender, vin: vin }
      { active: true }
    )
    
    ;; Log registration event
    (map-set registration-events
      { vin: vin, event-index: u0 }
      {
        event-type: "initial-registration",
        event-date: current-time,
        performed-by: tx-sender,
        details: "Vehicle registered for the first time"
      }
    )
    
    (var-set total-registrations (+ (var-get total-registrations) u1))
    (ok true)
  )
)

;; Transfer vehicle ownership
(define-public (transfer-ownership
    (vin (string-ascii 17))
    (new-owner principal)
  )
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicle-registry { vin: vin }) ERR-NOT-FOUND))
      (current-owner (get owner vehicle-data))
      (current-time stacks-block-height)
      (transfer-index (get-transfer-count vin))
    )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) ERR-UNAUTHORIZED)
    
    ;; Verify registration is active
    (asserts! (is-eq (get status vehicle-data) STATUS-ACTIVE) ERR-INVALID-STATUS)
    
    ;; Verify not expired
    (asserts! (< current-time (get expiration-date vehicle-data)) ERR-EXPIRED)
    
    ;; Record ownership transfer in history
    (map-set ownership-history
      { vin: vin, index: transfer-index }
      {
        previous-owner: current-owner,
        new-owner: new-owner,
        transfer-date: current-time,
        block-height: current-time
      }
    )
    
    ;; Update vehicle registry with new owner
    (map-set vehicle-registry
      { vin: vin }
      (merge vehicle-data {
        owner: new-owner,
        last-updated: current-time
      })
    )
    
    ;; Update owner-vehicles mapping
    (map-set owner-vehicles
      { owner: current-owner, vin: vin }
      { active: false }
    )
    (map-set owner-vehicles
      { owner: new-owner, vin: vin }
      { active: true }
    )
    
    ;; Increment transfer count
    (increment-transfer-count vin)
    
    ;; Log transfer event
    (let
      (
        (event-index (increment-event-count vin))
      )
      (map-set registration-events
        { vin: vin, event-index: event-index }
        {
          event-type: "ownership-transfer",
          event-date: current-time,
          performed-by: tx-sender,
          details: "Ownership transferred to new principal"
        }
      )
    )
    
    (ok true)
  )
)

;; Update registration status
(define-public (update-registration-status
    (vin (string-ascii 17))
    (new-status (string-ascii 20))
  )
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicle-registry { vin: vin }) ERR-NOT-FOUND))
      (current-owner (get owner vehicle-data))
      (current-time stacks-block-height)
    )
    ;; Only owner or contract owner can update status
    (asserts! (or (is-eq tx-sender current-owner) (is-contract-owner)) ERR-UNAUTHORIZED)
    
    ;; Update status
    (map-set vehicle-registry
      { vin: vin }
      (merge vehicle-data {
        status: new-status,
        last-updated: current-time
      })
    )
    
    ;; Log status change event
    (let
      (
        (event-index (increment-event-count vin))
      )
      (map-set registration-events
        { vin: vin, event-index: event-index }
        {
          event-type: "status-change",
          event-date: current-time,
          performed-by: tx-sender,
          details: "Registration status updated"
        }
      )
    )
    
    (ok true)
  )
)

;; Renew vehicle registration
(define-public (renew-registration
    (vin (string-ascii 17))
    (new-expiration-date uint)
  )
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicle-registry { vin: vin }) ERR-NOT-FOUND))
      (current-owner (get owner vehicle-data))
      (current-time stacks-block-height)
    )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) ERR-UNAUTHORIZED)
    
    ;; Update expiration date and potentially status
    (map-set vehicle-registry
      { vin: vin }
      (merge vehicle-data {
        expiration-date: new-expiration-date,
        status: STATUS-ACTIVE,
        last-updated: current-time
      })
    )
    
    ;; Log renewal event
    (let
      (
        (event-index (increment-event-count vin))
      )
      (map-set registration-events
        { vin: vin, event-index: event-index }
        {
          event-type: "registration-renewal",
          event-date: current-time,
          performed-by: tx-sender,
          details: "Vehicle registration renewed"
        }
      )
    )
    
    (ok true)
  )
)

;; Add custom registration event
(define-public (add-registration-event
    (vin (string-ascii 17))
    (event-type (string-ascii 50))
    (details (string-ascii 200))
  )
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicle-registry { vin: vin }) ERR-NOT-FOUND))
      (current-owner (get owner vehicle-data))
      (current-time stacks-block-height)
      (event-index (increment-event-count vin))
    )
    ;; Only owner or contract owner can add events
    (asserts! (or (is-eq tx-sender current-owner) (is-contract-owner)) ERR-UNAUTHORIZED)
    
    ;; Log the event
    (map-set registration-events
      { vin: vin, event-index: event-index }
      {
        event-type: event-type,
        event-date: current-time,
        performed-by: tx-sender,
        details: details
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get complete vehicle information
(define-read-only (get-vehicle-info (vin (string-ascii 17)))
  (map-get? vehicle-registry { vin: vin })
)

;; Get vehicle owner
(define-read-only (get-owner (vin (string-ascii 17)))
  (match (map-get? vehicle-registry { vin: vin })
    vehicle-data (some (get owner vehicle-data))
    none
  )
)

;; Get registration status
(define-read-only (get-registration-status (vin (string-ascii 17)))
  (match (map-get? vehicle-registry { vin: vin })
    vehicle-data (some (get status vehicle-data))
    none
  )
)

;; Verify if principal is owner of vehicle
(define-read-only (verify-ownership (vin (string-ascii 17)) (principal-to-check principal))
  (match (map-get? vehicle-registry { vin: vin })
    vehicle-data (is-eq (get owner vehicle-data) principal-to-check)
    false
  )
)

;; Check if vehicle is registered
(define-read-only (is-vehicle-registered (vin (string-ascii 17)))
  (is-some (map-get? vehicle-registry { vin: vin }))
)

;; Get ownership history entry
(define-read-only (get-ownership-transfer (vin (string-ascii 17)) (index uint))
  (map-get? ownership-history { vin: vin, index: index })
)

;; Get registration event
(define-read-only (get-registration-event (vin (string-ascii 17)) (event-index uint))
  (map-get? registration-events { vin: vin, event-index: event-index })
)

;; Get total number of ownership transfers for a vehicle
(define-read-only (get-total-transfers (vin (string-ascii 17)))
  (ok (get-transfer-count vin))
)

;; Get total number of events for a vehicle
(define-read-only (get-total-events (vin (string-ascii 17)))
  (ok (get-event-count-internal vin))
)

;; Get total registrations in system
(define-read-only (get-total-registrations)
  (ok (var-get total-registrations))
)

;; Check if registration is expired
(define-read-only (is-registration-expired (vin (string-ascii 17)))
  (match (map-get? vehicle-registry { vin: vin })
    vehicle-data (> stacks-block-height (get expiration-date vehicle-data))
    true
  )
)

;; Get registration expiration date
(define-read-only (get-expiration-date (vin (string-ascii 17)))
  (match (map-get? vehicle-registry { vin: vin })
    vehicle-data (some (get expiration-date vehicle-data))
    none
  )
)

;; Check if owner has vehicle
(define-read-only (does-owner-have-vehicle (owner principal) (vin (string-ascii 17)))
  (default-to false
    (get active (map-get? owner-vehicles { owner: owner, vin: vin }))
  )
)

;; title: vehicle-registry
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

