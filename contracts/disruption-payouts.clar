;; title: disruption-payouts
;; version: 1.0.0
;; summary: Parametric insurance contract for dust storm logistics disruptions
;; description: Manages policies and automatic payouts based on visibility and PM thresholds

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-unauthorized (err u301))
(define-constant err-invalid-params (err u302))
(define-constant err-policy-exists (err u303))
(define-constant err-policy-not-found (err u304))
(define-constant err-insufficient-funds (err u305))
(define-constant err-policy-expired (err u306))
(define-constant err-policy-inactive (err u307))
(define-constant err-payout-exists (err u308))
(define-constant err-conditions-not-met (err u309))
(define-constant err-invalid-threshold (err u310))

;; Policy status constants
(define-constant status-active u1)
(define-constant status-expired u2)
(define-constant status-paid-out u3)
(define-constant status-cancelled u4)

;; Data variables
(define-data-var admin principal contract-owner)
(define-data-var policy-counter uint u0)
(define-data-var payout-counter uint u0)
(define-data-var total-policies-value uint u0)
(define-data-var total-payouts uint u0)

;; Default thresholds
(define-data-var default-visibility-threshold uint u2000)  ;; 2 km in meters
(define-data-var default-pm10-threshold uint u150)  ;; ug/m3
(define-data-var default-pm25-threshold uint u55)  ;; ug/m3
(define-data-var default-duration-threshold uint u3)  ;; hours

;; Map to store insurance policies
(define-map policies
  uint
  {
    policy-holder: principal,
    coverage-amount: uint,  ;; in microSTX
    premium-paid: uint,
    start-time: uint,
    end-time: uint,
    status: uint,
    latitude: int,
    longitude: int,
    visibility-threshold: uint,  ;; meters
    pm10-threshold: uint,  ;; ug/m3
    pm25-threshold: uint,  ;; ug/m3
    duration-threshold: uint  ;; hours
  }
)

;; Map to track policy holder's policies
(define-map holder-policies
  principal
  (list 20 uint)  ;; list of policy IDs
)

;; Map to store payout records
(define-map payouts
  uint
  {
    policy-id: uint,
    recipient: principal,
    amount: uint,
    payout-time: uint,
    trigger-visibility: uint,
    trigger-pm-value: uint,
    trigger-duration: uint,
    event-data-hash: (buff 32)
  }
)

;; Map to track condition violations
(define-map condition-violations
  { policy-id: uint, timestamp: uint }
  {
    visibility: uint,
    pm10: uint,
    pm25: uint,
    duration: uint,
    location-match: bool
  }
)

;; Public functions

;; Create insurance policy
(define-public (create-policy
  (coverage-amount uint)
  (premium-paid uint)
  (duration-blocks uint)
  (latitude int)
  (longitude int)
  (visibility-threshold uint)
  (pm10-threshold uint)
  (pm25-threshold uint)
  (duration-threshold uint)
  )
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (policy-holder tx-sender)
      (start-time stacks-block-height)
      (end-time (+ stacks-block-height duration-blocks))
    )
    ;; Validations
    (asserts! (> coverage-amount u0) err-invalid-params)
    (asserts! (> duration-blocks u0) err-invalid-params)
    (asserts! (> visibility-threshold u0) err-invalid-threshold)
    (asserts! (> pm10-threshold u0) err-invalid-threshold)
    (asserts! (> pm25-threshold u0) err-invalid-threshold)
    (asserts! (> duration-threshold u0) err-invalid-threshold)
    
    ;; Transfer premium to contract
    (try! (stx-transfer? premium-paid policy-holder (as-contract tx-sender)))
    
    ;; Create policy
    (map-set policies policy-id
      {
        policy-holder: policy-holder,
        coverage-amount: coverage-amount,
        premium-paid: premium-paid,
        start-time: start-time,
        end-time: end-time,
        status: status-active,
        latitude: latitude,
        longitude: longitude,
        visibility-threshold: visibility-threshold,
        pm10-threshold: pm10-threshold,
        pm25-threshold: pm25-threshold,
        duration-threshold: duration-threshold
      }
    )
    
    ;; Update holder policies list
    (update-holder-policies policy-holder policy-id)
    
    ;; Update statistics
    (var-set policy-counter policy-id)
    (var-set total-policies-value (+ (var-get total-policies-value) coverage-amount))
    
    (ok policy-id)
  )
)

;; Fund contract for payouts
(define-public (fund-contract (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-params)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)

;; Execute payout for policy
(define-public (execute-payout
  (policy-id uint)
  (trigger-visibility uint)
  (trigger-pm-value uint)
  (trigger-duration uint)
  (event-data-hash (buff 32))
  )
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
      (payout-id (+ (var-get payout-counter) u1))
    )
    ;; Validations
    (asserts! (is-eq (get status policy) status-active) err-policy-inactive)
    (asserts! (<= stacks-block-height (get end-time policy)) err-policy-expired)
    (asserts! (>= stacks-block-height (get start-time policy)) err-invalid-params)
    
    ;; Check if conditions are met
    (asserts! 
      (are-conditions-met 
        policy 
        trigger-visibility 
        trigger-pm-value 
        trigger-duration
      )
      err-conditions-not-met
    )
    
    ;; Execute payout
    (try! (as-contract (stx-transfer? 
      (get coverage-amount policy)
      tx-sender
      (get policy-holder policy)
    )))
    
    ;; Record payout
    (map-set payouts payout-id
      {
        policy-id: policy-id,
        recipient: (get policy-holder policy),
        amount: (get coverage-amount policy),
        payout-time: stacks-block-height,
        trigger-visibility: trigger-visibility,
        trigger-pm-value: trigger-pm-value,
        trigger-duration: trigger-duration,
        event-data-hash: event-data-hash
      }
    )
    
    ;; Update policy status
    (map-set policies policy-id
      (merge policy { status: status-paid-out })
    )
    
    ;; Update statistics
    (var-set payout-counter payout-id)
    (var-set total-payouts (+ (var-get total-payouts) (get coverage-amount policy)))
    
    (ok payout-id)
  )
)

;; Cancel policy (admin only)
(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (is-eq (get status policy) status-active) err-policy-inactive)
    
    ;; Update status
    (map-set policies policy-id
      (merge policy { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Record condition violation for tracking
(define-public (record-violation
  (policy-id uint)
  (visibility uint)
  (pm10 uint)
  (pm25 uint)
  (duration uint)
  (location-match bool)
  )
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
    )
    (asserts! (is-eq (get status policy) status-active) err-policy-inactive)
    
    (map-set condition-violations
      { policy-id: policy-id, timestamp: stacks-block-height }
      {
        visibility: visibility,
        pm10: pm10,
        pm25: pm25,
        duration: duration,
        location-match: location-match
      }
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get policy details
(define-read-only (get-policy (policy-id uint))
  (map-get? policies policy-id)
)

;; Get payout details
(define-read-only (get-payout (payout-id uint))
  (map-get? payouts payout-id)
)

;; Get policies for holder
(define-read-only (get-holder-policies (holder principal))
  (map-get? holder-policies holder)
)

;; Get violation record
(define-read-only (get-violation (policy-id uint) (timestamp uint))
  (map-get? condition-violations { policy-id: policy-id, timestamp: timestamp })
)

;; Get contract statistics
(define-read-only (get-statistics)
  (ok {
    total-policies: (var-get policy-counter),
    total-payouts-count: (var-get payout-counter),
    total-policies-value: (var-get total-policies-value),
    total-payouts-value: (var-get total-payouts)
  })
)

;; Get default thresholds
(define-read-only (get-default-thresholds)
  (ok {
    visibility: (var-get default-visibility-threshold),
    pm10: (var-get default-pm10-threshold),
    pm25: (var-get default-pm25-threshold),
    duration: (var-get default-duration-threshold)
  })
)

;; Check if policy is active
(define-read-only (is-policy-active (policy-id uint))
  (match (map-get? policies policy-id)
    policy (ok (and 
      (is-eq (get status policy) status-active)
      (>= stacks-block-height (get start-time policy))
      (<= stacks-block-height (get end-time policy))
    ))
    (ok false)
  )
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

;; Private functions

;; Check if payout conditions are met
(define-private (are-conditions-met
  (policy { 
    visibility-threshold: uint,
    pm10-threshold: uint,
    pm25-threshold: uint,
    duration-threshold: uint,
    policy-holder: principal,
    coverage-amount: uint,
    premium-paid: uint,
    start-time: uint,
    end-time: uint,
    status: uint,
    latitude: int,
    longitude: int
  })
  (trigger-visibility uint)
  (trigger-pm-value uint)
  (trigger-duration uint)
  )
  (and
    ;; Visibility below threshold
    (<= trigger-visibility (get visibility-threshold policy))
    ;; PM above threshold (either PM10 or PM2.5)
    (or
      (>= trigger-pm-value (get pm10-threshold policy))
      (>= trigger-pm-value (get pm25-threshold policy))
    )
    ;; Duration meets threshold
    (>= trigger-duration (get duration-threshold policy))
  )
)

;; Update holder policies list
(define-private (update-holder-policies (holder principal) (policy-id uint))
  (let
    (
      (current-list (default-to (list) (map-get? holder-policies holder)))
    )
    (map-set holder-policies holder
      (unwrap! (as-max-len? (append current-list policy-id) u20) false)
    )
  )
)


