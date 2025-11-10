;; title: visibility-oracle
;; version: 1.0.0
;; summary: Oracle contract for visibility data from ASOS, lidar, and satellite sources
;; description: Collects and validates visibility measurements for dust storm monitoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-data-exists (err u103))
(define-constant err-not-found (err u104))
(define-constant err-invalid-source (err u105))

;; Data source types
(define-constant source-asos u1)
(define-constant source-lidar u2)
(define-constant source-satellite u3)

;; Data variables
(define-data-var admin principal contract-owner)
(define-data-var reading-counter uint u0)
(define-data-var min-visibility uint u0)  ;; meters
(define-data-var max-visibility uint u50000)  ;; 50 km max

;; Map to track authorized data providers
(define-map authorized-providers principal bool)

;; Map to store visibility readings
;; Key: reading-id, Value: reading data
(define-map visibility-readings
  uint
  {
    provider: principal,
    timestamp: uint,
    visibility: uint,  ;; in meters
    latitude: int,
    longitude: int,
    source-type: uint,
    data-hash: (buff 32)
  }
)

;; Map to track latest reading by location
(define-map location-latest-reading
  { latitude: int, longitude: int }
  uint  ;; reading-id
)

;; Map to track provider statistics
(define-map provider-stats
  principal
  {
    total-readings: uint,
    last-submission: uint
  }
)

;; Initialize contract owner as authorized provider
(map-set authorized-providers contract-owner true)

;; Public functions

;; Add authorized data provider
(define-public (add-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (ok (map-set authorized-providers provider true))
  )
)

;; Remove authorized data provider
(define-public (remove-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (ok (map-delete authorized-providers provider))
  )
)

;; Submit visibility reading
(define-public (submit-reading 
  (visibility uint)
  (latitude int)
  (longitude int)
  (source-type uint)
  (data-hash (buff 32))
  )
  (let
    (
      (reading-id (+ (var-get reading-counter) u1))
      (provider tx-sender)
      (timestamp stacks-block-height)
    )
    ;; Validations
    (asserts! (is-authorized-provider provider) err-unauthorized)
    (asserts! (is-valid-visibility visibility) err-invalid-data)
    (asserts! (is-valid-source source-type) err-invalid-source)
    (asserts! (is-valid-coordinates latitude longitude) err-invalid-data)
    
    ;; Store reading
    (map-set visibility-readings reading-id
      {
        provider: provider,
        timestamp: timestamp,
        visibility: visibility,
        latitude: latitude,
        longitude: longitude,
        source-type: source-type,
        data-hash: data-hash
      }
    )
    
    ;; Update location latest reading
    (map-set location-latest-reading
      { latitude: latitude, longitude: longitude }
      reading-id
    )
    
    ;; Update provider statistics
    (update-provider-stats provider timestamp)
    
    ;; Increment counter
    (var-set reading-counter reading-id)
    
    (ok reading-id)
  )
)

;; Update multiple readings in batch
(define-public (submit-batch-readings
  (readings (list 10 {
    visibility: uint,
    latitude: int,
    longitude: int,
    source-type: uint,
    data-hash: (buff 32)
  }))
  )
  (begin
    (asserts! (is-authorized-provider tx-sender) err-unauthorized)
    (ok (map process-single-reading readings))
  )
)

;; Read-only functions

;; Get visibility reading by ID
(define-read-only (get-reading (reading-id uint))
  (map-get? visibility-readings reading-id)
)

;; Get latest reading for a location
(define-read-only (get-latest-reading (latitude int) (longitude int))
  (match (map-get? location-latest-reading { latitude: latitude, longitude: longitude })
    reading-id (map-get? visibility-readings reading-id)
    none
  )
)

;; Check if provider is authorized
(define-read-only (is-authorized-provider (provider principal))
  (default-to false (map-get? authorized-providers provider))
)

;; Get provider statistics
(define-read-only (get-provider-stats (provider principal))
  (map-get? provider-stats provider)
)

;; Get current reading counter
(define-read-only (get-reading-count)
  (ok (var-get reading-counter))
)

;; Get admin
(define-read-only (get-admin)
  (ok (var-get admin))
)

;; Get visibility thresholds
(define-read-only (get-visibility-range)
  (ok { 
    min: (var-get min-visibility), 
    max: (var-get max-visibility) 
  })
)

;; Private functions

;; Validate visibility value
(define-private (is-valid-visibility (visibility uint))
  (and 
    (>= visibility (var-get min-visibility))
    (<= visibility (var-get max-visibility))
  )
)

;; Validate source type
(define-private (is-valid-source (source-type uint))
  (or 
    (is-eq source-type source-asos)
    (or
      (is-eq source-type source-lidar)
      (is-eq source-type source-satellite)
    )
  )
)

;; Validate coordinates (simplified: lat -90 to 90, lon -180 to 180)
(define-private (is-valid-coordinates (latitude int) (longitude int))
  (and
    (and (>= latitude -90000000) (<= latitude 90000000))  ;; scaled by 1M
    (and (>= longitude -180000000) (<= longitude 180000000))
  )
)

;; Update provider statistics
(define-private (update-provider-stats (provider principal) (timestamp uint))
  (let
    (
      (current-stats (default-to 
        { total-readings: u0, last-submission: u0 }
        (map-get? provider-stats provider)
      ))
    )
    (map-set provider-stats provider
      {
        total-readings: (+ (get total-readings current-stats) u1),
        last-submission: timestamp
      }
    )
  )
)

;; Process single reading from batch
(define-private (process-single-reading (reading {
  visibility: uint,
  latitude: int,
  longitude: int,
  source-type: uint,
  data-hash: (buff 32)
}))
  (submit-reading
    (get visibility reading)
    (get latitude reading)
    (get longitude reading)
    (get source-type reading)
    (get data-hash reading)
  )
)

