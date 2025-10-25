;; rewards-engine contract
;; Manages loyalty points, redemption, tiered membership, and fraud prevention

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-points (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-fraud-detected (err u106))

;; Membership tiers
(define-constant tier-bronze u0)
(define-constant tier-silver u1)
(define-constant tier-gold u2)
(define-constant tier-platinum u3)

;; Tier thresholds (annual spending in micro-units)
(define-constant silver-threshold u1000000000)
(define-constant gold-threshold u5000000000)
(define-constant platinum-threshold u10000000000)

;; Bonus multipliers (in basis points, 100 = 1%)
(define-constant bronze-multiplier u100)
(define-constant silver-multiplier u125)
(define-constant gold-multiplier u150)
(define-constant platinum-multiplier u200)

;; Data Variables
(define-data-var total-points-issued uint u0)
(define-data-var total-points-redeemed uint u0)

;; Data Maps
(define-map customer-balances principal uint)
(define-map customer-annual-spending principal uint)
(define-map customer-tier principal uint)
(define-map customer-lifetime-points principal uint)
(define-map customer-last-purchase principal uint)
(define-map customer-purchase-count principal uint)

(define-map merchant-rates principal uint)
(define-map merchant-active principal bool)
(define-map promotional-campaigns uint {
  merchant: principal,
  multiplier: uint,
  start-block: uint,
  end-block: uint,
  active: bool
})

(define-map redemption-history uint {
  customer: principal,
  merchant: principal,
  points: uint,
  block-height: uint
})

(define-map purchase-history uint {
  customer: principal,
  merchant: principal,
  amount: uint,
  points-earned: uint,
  block-height: uint
})

(define-data-var campaign-nonce uint u0)
(define-data-var redemption-nonce uint u0)
(define-data-var purchase-nonce uint u0)

;; Private Functions

(define-private (calculate-tier (annual-spending uint))
  (if (>= annual-spending platinum-threshold)
    tier-platinum
    (if (>= annual-spending gold-threshold)
      tier-gold
      (if (>= annual-spending silver-threshold)
        tier-silver
        tier-bronze))))

(define-private (get-tier-multiplier (tier uint))
  (if (is-eq tier tier-platinum)
    platinum-multiplier
    (if (is-eq tier tier-gold)
      gold-multiplier
      (if (is-eq tier tier-silver)
        silver-multiplier
        bronze-multiplier))))

(define-private (calculate-points (amount uint) (rate uint) (multiplier uint))
  (/ (* (* amount rate) multiplier) u10000))

(define-private (detect-fraud (customer principal) (points uint))
  (let (
    (last-purchase (default-to u0 (map-get? customer-last-purchase customer)))
    (purchase-count (default-to u0 (map-get? customer-purchase-count customer)))
    (avg-points (if (> purchase-count u0)
                  (/ (default-to u0 (map-get? customer-lifetime-points customer)) purchase-count)
                  u0))
  )
    ;; Flag if points earned are 10x average or if multiple purchases in same block
    (or
      (and (> avg-points u0) (> points (* avg-points u10)))
      (is-eq last-purchase burn-block-height))))

;; Public Functions

(define-public (register-merchant (merchant principal) (earning-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? merchant-active merchant)) err-already-exists)
    (map-set merchant-rates merchant earning-rate)
    (map-set merchant-active merchant true)
    (ok true)))

(define-public (update-merchant-rate (merchant principal) (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? merchant-active merchant)) err-not-found)
    (map-set merchant-rates merchant new-rate)
    (ok true)))

(define-public (issue-points (customer principal) (merchant principal) (purchase-amount uint))
  (let (
    (merchant-rate (default-to u100 (map-get? merchant-rates merchant)))
    (is-active (default-to false (map-get? merchant-active merchant)))
    (customer-spending (default-to u0 (map-get? customer-annual-spending customer)))
    (current-tier (calculate-tier customer-spending))
    (tier-mult (get-tier-multiplier current-tier))
    (base-points (calculate-points purchase-amount merchant-rate tier-mult))
    (current-balance (default-to u0 (map-get? customer-balances customer)))
    (lifetime-points (default-to u0 (map-get? customer-lifetime-points customer)))
    (purchase-count (default-to u0 (map-get? customer-purchase-count customer)))
  )
    (asserts! is-active err-unauthorized)
    (asserts! (> purchase-amount u0) err-invalid-amount)
    (asserts! (not (detect-fraud customer base-points)) err-fraud-detected)
    
    ;; Update customer data
    (map-set customer-balances customer (+ current-balance base-points))
    (map-set customer-annual-spending customer (+ customer-spending purchase-amount))
    (map-set customer-lifetime-points customer (+ lifetime-points base-points))
    (map-set customer-tier customer (calculate-tier (+ customer-spending purchase-amount)))
    (map-set customer-last-purchase customer burn-block-height)
    (map-set customer-purchase-count customer (+ purchase-count u1))
    
    ;; Record purchase
    (map-set purchase-history (var-get purchase-nonce) {
      customer: customer,
      merchant: merchant,
      amount: purchase-amount,
      points-earned: base-points,
      block-height: burn-block-height
    })
    (var-set purchase-nonce (+ (var-get purchase-nonce) u1))
    (var-set total-points-issued (+ (var-get total-points-issued) base-points))
    
    (ok base-points)))

(define-public (redeem-points (customer principal) (merchant principal) (points uint))
  (let (
    (current-balance (default-to u0 (map-get? customer-balances customer)))
    (is-active (default-to false (map-get? merchant-active merchant)))
  )
    (asserts! (is-eq tx-sender customer) err-unauthorized)
    (asserts! is-active err-unauthorized)
    (asserts! (>= current-balance points) err-insufficient-points)
    (asserts! (> points u0) err-invalid-amount)
    
    ;; Update balance
    (map-set customer-balances customer (- current-balance points))
    
    ;; Record redemption
    (map-set redemption-history (var-get redemption-nonce) {
      customer: customer,
      merchant: merchant,
      points: points,
      block-height: burn-block-height
    })
    (var-set redemption-nonce (+ (var-get redemption-nonce) u1))
    (var-set total-points-redeemed (+ (var-get total-points-redeemed) points))
    
    (ok true)))

(define-public (create-promotion (merchant principal) (multiplier uint) (duration uint))
  (let (
    (campaign-id (var-get campaign-nonce))
  )
    (asserts! (is-eq tx-sender merchant) err-unauthorized)
    (asserts! (default-to false (map-get? merchant-active merchant)) err-unauthorized)
    (asserts! (> multiplier u100) err-invalid-amount)
    
    (map-set promotional-campaigns campaign-id {
      merchant: merchant,
      multiplier: multiplier,
      start-block: burn-block-height,
      end-block: (+ burn-block-height duration),
      active: true
    })
    (var-set campaign-nonce (+ campaign-id u1))
    (ok campaign-id)))

;; Read-only Functions

(define-read-only (get-balance (customer principal))
  (ok (default-to u0 (map-get? customer-balances customer))))

(define-read-only (get-customer-tier (customer principal))
  (ok (default-to tier-bronze (map-get? customer-tier customer))))

(define-read-only (get-annual-spending (customer principal))
  (ok (default-to u0 (map-get? customer-annual-spending customer))))

(define-read-only (get-merchant-rate (merchant principal))
  (ok (default-to u100 (map-get? merchant-rates merchant))))

(define-read-only (is-merchant-active (merchant principal))
  (ok (default-to false (map-get? merchant-active merchant))))

(define-read-only (get-total-points-issued)
  (ok (var-get total-points-issued)))

(define-read-only (get-total-points-redeemed)
  (ok (var-get total-points-redeemed)))

(define-read-only (get-purchase-record (purchase-id uint))
  (ok (map-get? purchase-history purchase-id)))

(define-read-only (get-redemption-record (redemption-id uint))
  (ok (map-get? redemption-history redemption-id)))

(define-read-only (get-promotion (campaign-id uint))
  (ok (map-get? promotional-campaigns campaign-id)))

;; title: rewards-engine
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

