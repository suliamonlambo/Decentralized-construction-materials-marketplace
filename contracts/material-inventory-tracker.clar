;; Material Inventory Tracker Contract
;; Manages construction materials marketplace with bidding, quality verification, and logistics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-quantity (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-payment-failed (err u107))

;; Material Status
(define-constant status-available u1)
(define-constant status-reserved u2)
(define-constant status-in-transit u3)
(define-constant status-delivered u4)
(define-constant status-cancelled u5)

;; Bid Status
(define-constant bid-pending u1)
(define-constant bid-accepted u2)
(define-constant bid-rejected u3)
(define-constant bid-withdrawn u4)

;; Data Variables
(define-data-var material-nonce uint u0)
(define-data-var bid-nonce uint u0)
(define-data-var quality-record-nonce uint u0)
(define-data-var delivery-nonce uint u0)

;; Data Maps

;; Material Listings
(define-map materials
  { material-id: uint }
  {
    seller: principal,
    name: (string-ascii 100),
    quantity: uint,
    price-per-unit: uint,
    specifications: (string-ascii 500),
    status: uint,
    quality-verified: bool,
    created-at: uint,
    location: (string-ascii 100)
  }
)

;; Bids
(define-map bids
  { bid-id: uint }
  {
    material-id: uint,
    bidder: principal,
    bid-price-per-unit: uint,
    quantity: uint,
    status: uint,
    created-at: uint,
    notes: (string-ascii 200)
  }
)

;; Quality Records
(define-map quality-records
  { record-id: uint }
  {
    material-id: uint,
    verifier: principal,
    verification-data: (string-ascii 500),
    verified-at: uint,
    passed: bool
  }
)

;; Delivery Tracking
(define-map deliveries
  { delivery-id: uint }
  {
    material-id: uint,
    bid-id: uint,
    carrier: (string-ascii 100),
    pickup-location: (string-ascii 100),
    delivery-location: (string-ascii 100),
    status: uint,
    scheduled-date: uint,
    actual-delivery-date: (optional uint)
  }
)

;; Escrow for payments
(define-map escrows
  { bid-id: uint }
  {
    amount: uint,
    buyer: principal,
    seller: principal,
    released: bool
  }
)

;; Material by seller index
(define-map seller-materials
  { seller: principal, index: uint }
  { material-id: uint }
)

(define-map seller-material-count
  { seller: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-material (material-id uint))
  (map-get? materials { material-id: material-id })
)

(define-read-only (get-bid (bid-id uint))
  (map-get? bids { bid-id: bid-id })
)

(define-read-only (get-quality-record (record-id uint))
  (map-get? quality-records { record-id: record-id })
)

(define-read-only (get-delivery (delivery-id uint))
  (map-get? deliveries { delivery-id: delivery-id })
)

(define-read-only (get-escrow (bid-id uint))
  (map-get? escrows { bid-id: bid-id })
)

(define-read-only (get-material-nonce)
  (var-get material-nonce)
)

(define-read-only (get-bid-nonce)
  (var-get bid-nonce)
)

;; Public functions

;; List new material
(define-public (list-material
    (name (string-ascii 100))
    (quantity uint)
    (price-per-unit uint)
    (specifications (string-ascii 500))
    (location (string-ascii 100))
  )
  (let
    (
      (new-material-id (+ (var-get material-nonce) u1))
    )
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> price-per-unit u0) err-invalid-amount)
    
    (map-set materials
      { material-id: new-material-id }
      {
        seller: tx-sender,
        name: name,
        quantity: quantity,
        price-per-unit: price-per-unit,
        specifications: specifications,
        status: status-available,
        quality-verified: false,
        created-at: block-height,
        location: location
      }
    )
    
    ;; Update seller index
    (let
      (
        (seller-count (default-to { count: u0 } (map-get? seller-material-count { seller: tx-sender })))
      )
      (map-set seller-materials
        { seller: tx-sender, index: (get count seller-count) }
        { material-id: new-material-id }
      )
      (map-set seller-material-count
        { seller: tx-sender }
        { count: (+ (get count seller-count) u1) }
      )
    )
    
    (var-set material-nonce new-material-id)
    (ok new-material-id)
  )
)

;; Place bid on material
(define-public (place-bid
    (material-id uint)
    (bid-price-per-unit uint)
    (quantity uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (material (unwrap! (map-get? materials { material-id: material-id }) err-not-found))
      (new-bid-id (+ (var-get bid-nonce) u1))
    )
    (asserts! (is-eq (get status material) status-available) err-invalid-status)
    (asserts! (>= (get quantity material) quantity) err-insufficient-quantity)
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> bid-price-per-unit u0) err-invalid-amount)
    (asserts! (not (is-eq tx-sender (get seller material))) err-unauthorized)
    
    (map-set bids
      { bid-id: new-bid-id }
      {
        material-id: material-id,
        bidder: tx-sender,
        bid-price-per-unit: bid-price-per-unit,
        quantity: quantity,
        status: bid-pending,
        created-at: block-height,
        notes: notes
      }
    )
    
    (var-set bid-nonce new-bid-id)
    (ok new-bid-id)
  )
)

;; Accept bid (seller only)
(define-public (accept-bid (bid-id uint))
  (let
    (
      (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
      (material (unwrap! (map-get? materials { material-id: (get material-id bid) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller material)) err-unauthorized)
    (asserts! (is-eq (get status bid) bid-pending) err-invalid-status)
    (asserts! (is-eq (get status material) status-available) err-invalid-status)
    
    ;; Update bid status
    (map-set bids
      { bid-id: bid-id }
      (merge bid { status: bid-accepted })
    )
    
    ;; Reserve material
    (map-set materials
      { material-id: (get material-id bid) }
      (merge material { status: status-reserved })
    )
    
    (ok true)
  )
)

;; Verify quality (verifier role - simplified for this demo)
(define-public (verify-quality
    (material-id uint)
    (verification-data (string-ascii 500))
    (passed bool)
  )
  (let
    (
      (material (unwrap! (map-get? materials { material-id: material-id }) err-not-found))
      (new-record-id (+ (var-get quality-record-nonce) u1))
    )
    (map-set quality-records
      { record-id: new-record-id }
      {
        material-id: material-id,
        verifier: tx-sender,
        verification-data: verification-data,
        verified-at: block-height,
        passed: passed
      }
    )
    
    ;; Update material verification status
    (map-set materials
      { material-id: material-id }
      (merge material { quality-verified: passed })
    )
    
    (var-set quality-record-nonce new-record-id)
    (ok new-record-id)
  )
)

;; Coordinate delivery
(define-public (coordinate-delivery
    (material-id uint)
    (bid-id uint)
    (carrier (string-ascii 100))
    (pickup-location (string-ascii 100))
    (delivery-location (string-ascii 100))
    (scheduled-date uint)
  )
  (let
    (
      (material (unwrap! (map-get? materials { material-id: material-id }) err-not-found))
      (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
      (new-delivery-id (+ (var-get delivery-nonce) u1))
    )
    (asserts! (or (is-eq tx-sender (get seller material)) (is-eq tx-sender (get bidder bid))) err-unauthorized)
    (asserts! (is-eq (get status bid) bid-accepted) err-invalid-status)
    
    (map-set deliveries
      { delivery-id: new-delivery-id }
      {
        material-id: material-id,
        bid-id: bid-id,
        carrier: carrier,
        pickup-location: pickup-location,
        delivery-location: delivery-location,
        status: status-in-transit,
        scheduled-date: scheduled-date,
        actual-delivery-date: none
      }
    )
    
    ;; Update material status
    (map-set materials
      { material-id: material-id }
      (merge material { status: status-in-transit })
    )
    
    (var-set delivery-nonce new-delivery-id)
    (ok new-delivery-id)
  )
)

;; Confirm delivery
(define-public (confirm-delivery (delivery-id uint))
  (let
    (
      (delivery (unwrap! (map-get? deliveries { delivery-id: delivery-id }) err-not-found))
      (bid (unwrap! (map-get? bids { bid-id: (get bid-id delivery) }) err-not-found))
      (material (unwrap! (map-get? materials { material-id: (get material-id delivery) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get bidder bid)) err-unauthorized)
    
    ;; Update delivery
    (map-set deliveries
      { delivery-id: delivery-id }
      (merge delivery { 
        status: status-delivered,
        actual-delivery-date: (some block-height)
      })
    )
    
    ;; Update material status
    (map-set materials
      { material-id: (get material-id delivery) }
      (merge material { status: status-delivered })
    )
    
    (ok true)
  )
)

;; Settle payment with escrow
(define-public (create-escrow (bid-id uint))
  (let
    (
      (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
      (material (unwrap! (map-get? materials { material-id: (get material-id bid) }) err-not-found))
      (total-amount (* (get bid-price-per-unit bid) (get quantity bid)))
    )
    (asserts! (is-eq tx-sender (get bidder bid)) err-unauthorized)
    (asserts! (is-eq (get status bid) bid-accepted) err-invalid-status)
    
    ;; Transfer funds to contract (simplified - in production use STX transfer)
    (map-set escrows
      { bid-id: bid-id }
      {
        amount: total-amount,
        buyer: tx-sender,
        seller: (get seller material),
        released: false
      }
    )
    
    (ok total-amount)
  )
)

;; Release escrow payment after delivery confirmation
(define-public (release-payment (bid-id uint))
  (let
    (
      (escrow (unwrap! (map-get? escrows { bid-id: bid-id }) err-not-found))
      (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get buyer escrow)) err-unauthorized)
    (asserts! (not (get released escrow)) err-invalid-status)
    
    ;; Update escrow
    (map-set escrows
      { bid-id: bid-id }
      (merge escrow { released: true })
    )
    
    ;; In production, transfer STX to seller
    (ok (get amount escrow))
  )
)

;; Update material quantity (seller only)
(define-public (update-material-quantity (material-id uint) (new-quantity uint))
  (let
    (
      (material (unwrap! (map-get? materials { material-id: material-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller material)) err-unauthorized)
    (asserts! (> new-quantity u0) err-invalid-amount)
    
    (map-set materials
      { material-id: material-id }
      (merge material { quantity: new-quantity })
    )
    
    (ok true)
  )
)

;; Cancel material listing (seller only, if not reserved)
(define-public (cancel-material-listing (material-id uint))
  (let
    (
      (material (unwrap! (map-get? materials { material-id: material-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller material)) err-unauthorized)
    (asserts! (is-eq (get status material) status-available) err-invalid-status)
    
    (map-set materials
      { material-id: material-id }
      (merge material { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Withdraw bid (bidder only, if pending)
(define-public (withdraw-bid (bid-id uint))
  (let
    (
      (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get bidder bid)) err-unauthorized)
    (asserts! (is-eq (get status bid) bid-pending) err-invalid-status)
    
    (map-set bids
      { bid-id: bid-id }
      (merge bid { status: bid-withdrawn })
    )
    
    (ok true)
  )
)


;; title: material-inventory-tracker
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

