;; title: wearable-integrator
;; version: 1.0.0
;; summary: Connect to Fitbit, Apple Health, Strava APIs for automatic activity tracking
;; description: Handles wearable device data integration and activity verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-device-exists (err u104))
(define-constant err-invalid-device (err u105))

;; Device type constants
(define-constant device-fitbit "fitbit")
(define-constant device-apple-health "apple-health")
(define-constant device-strava "strava")

;; Data Variables
(define-data-var activity-id-nonce uint u0)
(define-data-var device-id-nonce uint u0)

;; Data Maps
(define-map devices
  { id: uint }
  {
    owner: principal,
    device-type: (string-ascii 20),
    device-identifier: (string-ascii 100),
    auth-token: (string-ascii 200),
    is-active: bool,
    registered-at: uint,
    last-sync: uint
  }
)

(define-map user-devices
  { user: principal, index: uint }
  { device-id: uint }
)

(define-map user-device-count
  { user: principal }
  { count: uint }
)

(define-map activities
  { id: uint }
  {
    user: principal,
    device-id: uint,
    activity-type: (string-ascii 30),
    steps: uint,
    calories: uint,
    duration: uint,
    distance: uint,
    heart-rate-avg: uint,
    recorded-at: uint,
    synced-at: uint
  }
)

(define-map user-activities
  { user: principal, index: uint }
  { activity-id: uint }
)

(define-map user-activity-count
  { user: principal }
  { count: uint }
)

(define-map device-stats
  { device-id: uint }
  {
    total-activities: uint,
    total-steps: uint,
    total-calories: uint,
    total-distance: uint
  }
)

;; Read-Only Functions

(define-read-only (get-device (id uint))
  (ok (map-get? devices { id: id }))
)

(define-read-only (get-activity (id uint))
  (ok (map-get? activities { id: id }))
)

(define-read-only (get-user-device-count (user principal))
  (default-to
    { count: u0 }
    (map-get? user-device-count { user: user })
  )
)

(define-read-only (get-user-activity-count (user principal))
  (default-to
    { count: u0 }
    (map-get? user-activity-count { user: user })
  )
)

(define-read-only (get-user-device-by-index (user principal) (index uint))
  (match (map-get? user-devices { user: user, index: index })
    entry (get-device (get device-id entry))
    (ok none)
  )
)

(define-read-only (get-user-activity-by-index (user principal) (index uint))
  (match (map-get? user-activities { user: user, index: index })
    entry (get-activity (get activity-id entry))
    (ok none)
  )
)

(define-read-only (get-device-stats (device-id uint))
  (ok (map-get? device-stats { device-id: device-id }))
)

(define-read-only (is-valid-device-type (device-type (string-ascii 20)))
  (or
    (is-eq device-type device-fitbit)
    (or
      (is-eq device-type device-apple-health)
      (is-eq device-type device-strava)
    )
  )
)

;; Private Functions

(define-private (is-device-owner (device-id uint) (user principal))
  (match (map-get? devices { id: device-id })
    device (is-eq (get owner device) user)
    false
  )
)

(define-private (increment-user-device-count (user principal))
  (let
    (
      (current-count (get count (get-user-device-count user)))
    )
    (map-set user-device-count
      { user: user }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (increment-user-activity-count (user principal))
  (let
    (
      (current-count (get count (get-user-activity-count user)))
    )
    (map-set user-activity-count
      { user: user }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (update-device-stats
    (device-id uint)
    (steps uint)
    (calories uint)
    (distance uint)
  )
  (let
    (
      (current-stats (default-to
        { total-activities: u0, total-steps: u0, total-calories: u0, total-distance: u0 }
        (map-get? device-stats { device-id: device-id })
      ))
    )
    (map-set device-stats
      { device-id: device-id }
      {
        total-activities: (+ (get total-activities current-stats) u1),
        total-steps: (+ (get total-steps current-stats) steps),
        total-calories: (+ (get total-calories current-stats) calories),
        total-distance: (+ (get total-distance current-stats) distance)
      }
    )
    true
  )
)

;; Public Functions

(define-public (register-device
    (device-type (string-ascii 20))
    (device-identifier (string-ascii 100))
    (auth-token (string-ascii 200))
  )
  (let
    (
      (new-id (+ (var-get device-id-nonce) u1))
      (user-index (increment-user-device-count tx-sender))
    )
    (asserts! (is-valid-device-type device-type) err-invalid-input)
    (asserts! (> (len device-identifier) u0) err-invalid-input)
    (asserts! (> (len auth-token) u0) err-invalid-input)
    
    (map-set devices
      { id: new-id }
      {
        owner: tx-sender,
        device-type: device-type,
        device-identifier: device-identifier,
        auth-token: auth-token,
        is-active: true,
        registered-at: stacks-block-height,
        last-sync: stacks-block-height
      }
    )
    
    (map-set user-devices
      { user: tx-sender, index: user-index }
      { device-id: new-id }
    )
    
    (var-set device-id-nonce new-id)
    (ok new-id)
  )
)

(define-public (log-activity
    (device-id uint)
    (activity-type (string-ascii 30))
    (steps uint)
    (calories uint)
    (duration uint)
    (distance uint)
    (heart-rate-avg uint)
  )
  (let
    (
      (new-id (+ (var-get activity-id-nonce) u1))
      (user-index (increment-user-activity-count tx-sender))
      (device (unwrap! (map-get? devices { id: device-id }) err-not-found))
    )
    (asserts! (is-eq (get owner device) tx-sender) err-unauthorized)
    (asserts! (get is-active device) err-invalid-device)
    (asserts! (> (len activity-type) u0) err-invalid-input)
    
    (map-set activities
      { id: new-id }
      {
        user: tx-sender,
        device-id: device-id,
        activity-type: activity-type,
        steps: steps,
        calories: calories,
        duration: duration,
        distance: distance,
        heart-rate-avg: heart-rate-avg,
        recorded-at: stacks-block-height,
        synced-at: stacks-block-height
      }
    )
    
    (map-set user-activities
      { user: tx-sender, index: user-index }
      { activity-id: new-id }
    )
    
    (map-set devices
      { id: device-id }
      (merge device { last-sync: stacks-block-height })
    )
    
    (update-device-stats device-id steps calories distance)
    
    (var-set activity-id-nonce new-id)
    (ok new-id)
  )
)

(define-public (deactivate-device (device-id uint))
  (let
    (
      (device (unwrap! (map-get? devices { id: device-id }) err-not-found))
    )
    (asserts! (is-eq (get owner device) tx-sender) err-unauthorized)
    
    (map-set devices
      { id: device-id }
      (merge device { is-active: false })
    )
    (ok true)
  )
)

(define-public (reactivate-device (device-id uint))
  (let
    (
      (device (unwrap! (map-get? devices { id: device-id }) err-not-found))
    )
    (asserts! (is-eq (get owner device) tx-sender) err-unauthorized)
    
    (map-set devices
      { id: device-id }
      (merge device { is-active: true })
    )
    (ok true)
  )
)

(define-public (update-device-token (device-id uint) (new-token (string-ascii 200)))
  (let
    (
      (device (unwrap! (map-get? devices { id: device-id }) err-not-found))
    )
    (asserts! (is-eq (get owner device) tx-sender) err-unauthorized)
    (asserts! (> (len new-token) u0) err-invalid-input)
    
    (map-set devices
      { id: device-id }
      (merge device { auth-token: new-token })
    )
    (ok true)
  )
)

