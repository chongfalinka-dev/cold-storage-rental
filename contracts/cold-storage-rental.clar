;; Cold Storage Rental Service Smart Contract
;; A decentralized system for managing pay-per-use cold storage unit rentals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-unit-unavailable (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-rental-active (err u106))
(define-constant err-rental-expired (err u107))
(define-constant err-already-exists (err u108))
(define-constant err-invalid-duration (err u109))
(define-constant err-not-verified (err u110))
(define-constant err-invalid-dimensions (err u111))
(define-constant err-withdrawal-failed (err u112))

;; Minimum rental duration in blocks (approximately 1 hour)
(define-constant min-rental-blocks u6)
;; Security deposit percentage (20%)
(define-constant deposit-percentage u20)
;; Blocks per day (approximately 144 blocks)
(define-constant blocks-per-day u144)

;; Data Variables
(define-data-var next-unit-id uint u1)
(define-data-var next-rental-id uint u1)
(define-data-var platform-fee-percentage uint u5)
(define-data-var total-platform-revenue uint u0)

;; Storage Unit Structure
(define-map storage-units
  { unit-id: uint }
  {
    owner: principal,
    location-hash: (string-ascii 64),
    width-cm: uint,
    height-cm: uint,
    depth-cm: uint,
    price-per-block: uint,
    security-level: uint,
    temperature-controlled: bool,
    is-available: bool,
    is-verified: bool,
    total-rentals: uint,
    total-revenue: uint,
    created-at: uint,
    last-maintenance: uint
  }
)

;; Rental Agreement Structure
(define-map rental-agreements
  { rental-id: uint }
  {
    unit-id: uint,
    renter: principal,
    start-block: uint,
    end-block: uint,
    total-cost: uint,
    deposit-amount: uint,
    is-active: bool,
    ended-early: bool,
    refund-amount: uint
  }
)

;; Active Rentals by Unit
(define-map unit-active-rental
  { unit-id: uint }
  { rental-id: uint }
)

;; Renter History
(define-map renter-rental-count
  { renter: principal }
  { count: uint }
)

;; Owner Earnings
(define-map owner-earnings
  { owner: principal }
  { available-balance: uint, total-earned: uint }
)

;; Verification Records
(define-map verification-records
  { unit-id: uint }
  {
    verifier: principal,
    verified-at: uint,
    condition-score: uint,
    notes-hash: (string-ascii 64)
  }
)

;; Maintenance Logs
(define-map maintenance-logs
  { unit-id: uint, log-index: uint }
  {
    performed-by: principal,
    performed-at: uint,
    maintenance-type: (string-ascii 32),
    cost: uint
  }
)

(define-map unit-maintenance-count
  { unit-id: uint }
  { count: uint }
)

;; Private Helper Functions

(define-private (calculate-volume (width uint) (height uint) (depth uint))
  (* (* width height) depth)
)

(define-private (calculate-deposit (rental-cost uint))
  (/ (* rental-cost deposit-percentage) u100)
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-rental-cost (price-per-block uint) (duration uint))
  (* price-per-block duration)
)

(define-private (is-rental-expired (end-block uint))
  (>= stacks-block-height end-block)
)

;; Read-Only Functions

(define-read-only (get-storage-unit (unit-id uint))
  (map-get? storage-units { unit-id: unit-id })
)

(define-read-only (get-rental-agreement (rental-id uint))
  (map-get? rental-agreements { rental-id: rental-id })
)

(define-read-only (get-unit-active-rental (unit-id uint))
  (map-get? unit-active-rental { unit-id: unit-id })
)

(define-read-only (get-owner-earnings (owner principal))
  (default-to 
    { available-balance: u0, total-earned: u0 }
    (map-get? owner-earnings { owner: owner })
  )
)

(define-read-only (get-renter-history (renter principal))
  (default-to
    { count: u0 }
    (map-get? renter-rental-count { renter: renter })
  )
)

(define-read-only (get-verification-record (unit-id uint))
  (map-get? verification-records { unit-id: unit-id })
)

(define-read-only (get-maintenance-log (unit-id uint) (log-index uint))
  (map-get? maintenance-logs { unit-id: unit-id, log-index: log-index })
)

(define-read-only (get-unit-maintenance-count (unit-id uint))
  (default-to
    { count: u0 }
    (map-get? unit-maintenance-count { unit-id: unit-id })
  )
)

(define-read-only (calculate-cost-estimate (unit-id uint) (duration-blocks uint))
  (match (get-storage-unit unit-id)
    unit-data 
    (let
      (
        (rental-cost (calculate-rental-cost (get price-per-block unit-data) duration-blocks))
        (deposit (calculate-deposit rental-cost))
      )
      (ok { rental-cost: rental-cost, deposit: deposit, total: (+ rental-cost deposit) })
    )
    err-not-found
  )
)

(define-read-only (is-unit-available (unit-id uint))
  (match (get-storage-unit unit-id)
    unit-data
    (ok (and 
      (get is-available unit-data)
      (get is-verified unit-data)
      (is-none (map-get? unit-active-rental { unit-id: unit-id }))
    ))
    err-not-found
  )
)

(define-read-only (get-platform-stats)
  (ok {
    total-units: (- (var-get next-unit-id) u1),
    total-rentals: (- (var-get next-rental-id) u1),
    platform-revenue: (var-get total-platform-revenue),
    platform-fee: (var-get platform-fee-percentage)
  })
)

;; Public Functions

(define-public (register-storage-unit 
  (location-hash (string-ascii 64))
  (width-cm uint)
  (height-cm uint) 
  (depth-cm uint)
  (price-per-block uint)
  (security-level uint)
  (temperature-controlled bool)
)
  (let
    (
      (unit-id (var-get next-unit-id))
      (volume (calculate-volume width-cm height-cm depth-cm))
    )
    (asserts! (> width-cm u0) err-invalid-dimensions)
    (asserts! (> height-cm u0) err-invalid-dimensions)
    (asserts! (> depth-cm u0) err-invalid-dimensions)
    (asserts! (> price-per-block u0) err-invalid-amount)
    (asserts! (<= security-level u5) err-invalid-amount)
    
    (map-set storage-units
      { unit-id: unit-id }
      {
        owner: tx-sender,
        location-hash: location-hash,
        width-cm: width-cm,
        height-cm: height-cm,
        depth-cm: depth-cm,
        price-per-block: price-per-block,
        security-level: security-level,
        temperature-controlled: temperature-controlled,
        is-available: false,
        is-verified: false,
        total-rentals: u0,
        total-revenue: u0,
        created-at: stacks-block-height,
        last-maintenance: stacks-block-height
      }
    )
    
    (var-set next-unit-id (+ unit-id u1))
    (ok unit-id)
  )
)

(define-public (verify-storage-unit 
  (unit-id uint)
  (condition-score uint)
  (notes-hash (string-ascii 64))
)
  (let
    (
      (unit-data (unwrap! (get-storage-unit unit-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= condition-score u100) err-invalid-amount)
    
    (map-set verification-records
      { unit-id: unit-id }
      {
        verifier: tx-sender,
        verified-at: stacks-block-height,
        condition-score: condition-score,
        notes-hash: notes-hash
      }
    )
    
    (map-set storage-units
      { unit-id: unit-id }
      (merge unit-data { is-verified: true, is-available: true })
    )
    
    (ok true)
  )
)

(define-public (update-unit-pricing (unit-id uint) (new-price-per-block uint))
  (let
    (
      (unit-data (unwrap! (get-storage-unit unit-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner unit-data)) err-unauthorized)
    (asserts! (> new-price-per-block u0) err-invalid-amount)
    (asserts! (is-none (map-get? unit-active-rental { unit-id: unit-id })) err-rental-active)
    
    (map-set storage-units
      { unit-id: unit-id }
      (merge unit-data { price-per-block: new-price-per-block })
    )
    
    (ok true)
  )
)

(define-public (toggle-unit-availability (unit-id uint))
  (let
    (
      (unit-data (unwrap! (get-storage-unit unit-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner unit-data)) err-unauthorized)
    (asserts! (get is-verified unit-data) err-not-verified)
    (asserts! (is-none (map-get? unit-active-rental { unit-id: unit-id })) err-rental-active)
    
    (map-set storage-units
      { unit-id: unit-id }
      (merge unit-data { is-available: (not (get is-available unit-data)) })
    )
    
    (ok true)
  )
)

(define-public (rent-storage-unit (unit-id uint) (duration-blocks uint))
  (let
    (
      (unit-data (unwrap! (get-storage-unit unit-id) err-not-found))
      (rental-id (var-get next-rental-id))
      (rental-cost (calculate-rental-cost (get price-per-block unit-data) duration-blocks))
      (deposit (calculate-deposit rental-cost))
      (total-payment (+ rental-cost deposit))
      (platform-fee (calculate-platform-fee rental-cost))
      (owner-payment (- rental-cost platform-fee))
      (owner-current (get-owner-earnings (get owner unit-data)))
      (renter-history (get-renter-history tx-sender))
    )
    (asserts! (>= duration-blocks min-rental-blocks) err-invalid-duration)
    (asserts! (get is-available unit-data) err-unit-unavailable)
    (asserts! (get is-verified unit-data) err-not-verified)
    (asserts! (is-none (map-get? unit-active-rental { unit-id: unit-id })) err-rental-active)
    
    (try! (stx-transfer? total-payment tx-sender (as-contract tx-sender)))
    
    (map-set rental-agreements
      { rental-id: rental-id }
      {
        unit-id: unit-id,
        renter: tx-sender,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration-blocks),
        total-cost: rental-cost,
        deposit-amount: deposit,
        is-active: true,
        ended-early: false,
        refund-amount: u0
      }
    )
    
    (map-set unit-active-rental
      { unit-id: unit-id }
      { rental-id: rental-id }
    )
    
    (map-set owner-earnings
      { owner: (get owner unit-data) }
      {
        available-balance: (+ (get available-balance owner-current) owner-payment),
        total-earned: (+ (get total-earned owner-current) owner-payment)
      }
    )
    
    (map-set storage-units
      { unit-id: unit-id }
      (merge unit-data {
        total-rentals: (+ (get total-rentals unit-data) u1),
        total-revenue: (+ (get total-revenue unit-data) rental-cost)
      })
    )
    
    (map-set renter-rental-count
      { renter: tx-sender }
      { count: (+ (get count renter-history) u1) }
    )
    
    (var-set total-platform-revenue (+ (var-get total-platform-revenue) platform-fee))
    (var-set next-rental-id (+ rental-id u1))
    
    (ok rental-id)
  )
)

(define-public (end-rental (rental-id uint))
  (let
    (
      (rental-data (unwrap! (get-rental-agreement rental-id) err-not-found))
      (unit-data (unwrap! (get-storage-unit (get unit-id rental-data)) err-not-found))
      (is-expired (is-rental-expired (get end-block rental-data)))
      (refund-amount (get deposit-amount rental-data))
    )
    (asserts! (or 
      (is-eq tx-sender (get renter rental-data))
      (is-eq tx-sender (get owner unit-data))
      is-expired
    ) err-unauthorized)
    (asserts! (get is-active rental-data) err-not-found)
    
    (map-set rental-agreements
      { rental-id: rental-id }
      (merge rental-data {
        is-active: false,
        ended-early: (not is-expired),
        refund-amount: refund-amount
      })
    )
    
    (map-delete unit-active-rental { unit-id: (get unit-id rental-data) })
    
    (try! (as-contract (stx-transfer? refund-amount tx-sender (get renter rental-data))))
    
    (ok true)
  )
)

(define-public (extend-rental (rental-id uint) (additional-blocks uint))
  (let
    (
      (rental-data (unwrap! (get-rental-agreement rental-id) err-not-found))
      (unit-data (unwrap! (get-storage-unit (get unit-id rental-data)) err-not-found))
      (extension-cost (calculate-rental-cost (get price-per-block unit-data) additional-blocks))
      (platform-fee (calculate-platform-fee extension-cost))
      (owner-payment (- extension-cost platform-fee))
      (owner-current (get-owner-earnings (get owner unit-data)))
    )
    (asserts! (is-eq tx-sender (get renter rental-data)) err-unauthorized)
    (asserts! (get is-active rental-data) err-not-found)
    (asserts! (>= additional-blocks min-rental-blocks) err-invalid-duration)
    
    (try! (stx-transfer? extension-cost tx-sender (as-contract tx-sender)))
    
    (map-set rental-agreements
      { rental-id: rental-id }
      (merge rental-data {
        end-block: (+ (get end-block rental-data) additional-blocks),
        total-cost: (+ (get total-cost rental-data) extension-cost)
      })
    )
    
    (map-set owner-earnings
      { owner: (get owner unit-data) }
      {
        available-balance: (+ (get available-balance owner-current) owner-payment),
        total-earned: (+ (get total-earned owner-current) owner-payment)
      }
    )
    
    (var-set total-platform-revenue (+ (var-get total-platform-revenue) platform-fee))
    
    (ok true)
  )
)

(define-public (withdraw-earnings)
  (let
    (
      (earnings (get-owner-earnings tx-sender))
      (available (get available-balance earnings))
    )
    (asserts! (> available u0) err-invalid-amount)
    
    (map-set owner-earnings
      { owner: tx-sender }
      {
        available-balance: u0,
        total-earned: (get total-earned earnings)
      }
    )
    
    (try! (as-contract (stx-transfer? available tx-sender tx-sender)))
    
    (ok available)
  )
)

(define-public (log-maintenance 
  (unit-id uint)
  (maintenance-type (string-ascii 32))
  (cost uint)
)
  (let
    (
      (unit-data (unwrap! (get-storage-unit unit-id) err-not-found))
      (log-count (get-unit-maintenance-count unit-id))
      (log-index (get count log-count))
    )
    (asserts! (is-eq tx-sender (get owner unit-data)) err-unauthorized)
    
    (map-set maintenance-logs
      { unit-id: unit-id, log-index: log-index }
      {
        performed-by: tx-sender,
        performed-at: stacks-block-height,
        maintenance-type: maintenance-type,
        cost: cost
      }
    )
    
    (map-set unit-maintenance-count
      { unit-id: unit-id }
      { count: (+ log-index u1) }
    )
    
    (map-set storage-units
      { unit-id: unit-id }
      (merge unit-data { last-maintenance: stacks-block-height })
    )
    
    (ok log-index)
  )
)

(define-public (update-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u20) err-invalid-amount)
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)


