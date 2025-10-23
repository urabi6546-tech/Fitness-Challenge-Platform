;; title: challenge-manager
;; version: 1.0.0
;; summary: Create custom challenges, manage teams, calculate scores, and send notifications
;; description: Manages fitness challenges, teams, scoring, and notifications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-challenge-ended (err u204))
(define-constant err-already-joined (err u205))
(define-constant err-team-full (err u206))

;; Challenge type constants
(define-constant challenge-steps "steps")
(define-constant challenge-distance "distance")
(define-constant challenge-calories "calories")
(define-constant challenge-duration "duration")

;; Data Variables
(define-data-var challenge-id-nonce uint u0)
(define-data-var team-id-nonce uint u0)
(define-data-var notification-id-nonce uint u0)

;; Data Maps
(define-map challenges
  { id: uint }
  {
    creator: principal,
    name: (string-utf8 100),
    challenge-type: (string-ascii 20),
    target-value: uint,
    duration-days: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    max-team-size: uint,
    created-at: uint
  }
)

(define-map teams
  { id: uint }
  {
    challenge-id: uint,
    name: (string-utf8 50),
    leader: principal,
    member-count: uint,
    total-score: uint,
    created-at: uint
  }
)

(define-map team-members
  { team-id: uint, member: principal }
  { joined-at: uint, individual-score: uint }
)

(define-map user-teams
  { user: principal, challenge-id: uint }
  { team-id: uint }
)

(define-map challenge-participants
  { challenge-id: uint, user: principal }
  { team-id: uint, score: uint, joined-at: uint }
)

(define-map leaderboard
  { challenge-id: uint, rank: uint }
  { team-id: uint, score: uint }
)

(define-map notifications
  { id: uint }
  {
    recipient: principal,
    message: (string-utf8 200),
    notification-type: (string-ascii 30),
    is-read: bool,
    created-at: uint
  }
)

(define-map user-notifications
  { user: principal, index: uint }
  { notification-id: uint }
)

(define-map user-notification-count
  { user: principal }
  { count: uint }
)

;; Read-Only Functions

(define-read-only (get-challenge (id uint))
  (ok (map-get? challenges { id: id }))
)

(define-read-only (get-team (id uint))
  (ok (map-get? teams { id: id }))
)

(define-read-only (get-team-member (team-id uint) (member principal))
  (ok (map-get? team-members { team-id: team-id, member: member }))
)

(define-read-only (get-user-team (user principal) (challenge-id uint))
  (ok (map-get? user-teams { user: user, challenge-id: challenge-id }))
)

(define-read-only (get-participant (challenge-id uint) (user principal))
  (ok (map-get? challenge-participants { challenge-id: challenge-id, user: user }))
)

(define-read-only (get-leaderboard-entry (challenge-id uint) (rank uint))
  (ok (map-get? leaderboard { challenge-id: challenge-id, rank: rank }))
)

(define-read-only (get-notification (id uint))
  (ok (map-get? notifications { id: id }))
)

(define-read-only (get-user-notification-count (user principal))
  (default-to
    { count: u0 }
    (map-get? user-notification-count { user: user })
  )
)

(define-read-only (is-valid-challenge-type (challenge-type (string-ascii 20)))
  (or
    (is-eq challenge-type challenge-steps)
    (or
      (is-eq challenge-type challenge-distance)
      (or
        (is-eq challenge-type challenge-calories)
        (is-eq challenge-type challenge-duration)
      )
    )
  )
)

;; Private Functions

(define-private (is-challenge-creator (challenge-id uint) (user principal))
  (match (map-get? challenges { id: challenge-id })
    challenge (is-eq (get creator challenge) user)
    false
  )
)

(define-private (is-team-leader (team-id uint) (user principal))
  (match (map-get? teams { id: team-id })
    team (is-eq (get leader team) user)
    false
  )
)

(define-private (increment-user-notification-count (user principal))
  (let
    (
      (current-count (get count (get-user-notification-count user)))
    )
    (map-set user-notification-count
      { user: user }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (calculate-end-block (start-block uint) (duration-days uint))
  (+ start-block (* duration-days u144))
)

;; Public Functions

(define-public (create-challenge
    (name (string-utf8 100))
    (challenge-type (string-ascii 20))
    (target-value uint)
    (duration-days uint)
    (max-team-size uint)
  )
  (let
    (
      (new-id (+ (var-get challenge-id-nonce) u1))
      (start-block stacks-block-height)
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (is-valid-challenge-type challenge-type) err-invalid-input)
    (asserts! (> target-value u0) err-invalid-input)
    (asserts! (> duration-days u0) err-invalid-input)
    (asserts! (> max-team-size u0) err-invalid-input)
    
    (map-set challenges
      { id: new-id }
      {
        creator: tx-sender,
        name: name,
        challenge-type: challenge-type,
        target-value: target-value,
        duration-days: duration-days,
        start-block: start-block,
        end-block: (calculate-end-block start-block duration-days),
        is-active: true,
        max-team-size: max-team-size,
        created-at: stacks-block-height
      }
    )
    
    (var-set challenge-id-nonce new-id)
    (ok new-id)
  )
)

(define-public (create-team
    (challenge-id uint)
    (team-name (string-utf8 50))
  )
  (let
    (
      (new-id (+ (var-get team-id-nonce) u1))
      (challenge (unwrap! (map-get? challenges { id: challenge-id }) err-not-found))
    )
    (asserts! (get is-active challenge) err-challenge-ended)
    (asserts! (> (len team-name) u0) err-invalid-input)
    (asserts! (is-none (map-get? user-teams { user: tx-sender, challenge-id: challenge-id })) err-already-joined)
    
    (map-set teams
      { id: new-id }
      {
        challenge-id: challenge-id,
        name: team-name,
        leader: tx-sender,
        member-count: u1,
        total-score: u0,
        created-at: stacks-block-height
      }
    )
    
    (map-set team-members
      { team-id: new-id, member: tx-sender }
      { joined-at: stacks-block-height, individual-score: u0 }
    )
    
    (map-set user-teams
      { user: tx-sender, challenge-id: challenge-id }
      { team-id: new-id }
    )
    
    (map-set challenge-participants
      { challenge-id: challenge-id, user: tx-sender }
      { team-id: new-id, score: u0, joined-at: stacks-block-height }
    )
    
    (var-set team-id-nonce new-id)
    (ok new-id)
  )
)

(define-public (join-team (team-id uint))
  (let
    (
      (team (unwrap! (map-get? teams { id: team-id }) err-not-found))
      (challenge (unwrap! (map-get? challenges { id: (get challenge-id team) }) err-not-found))
    )
    (asserts! (get is-active challenge) err-challenge-ended)
    (asserts! (< (get member-count team) (get max-team-size challenge)) err-team-full)
    (asserts! (is-none (map-get? user-teams { user: tx-sender, challenge-id: (get challenge-id team) })) err-already-joined)
    
    (map-set teams
      { id: team-id }
      (merge team { member-count: (+ (get member-count team) u1) })
    )
    
    (map-set team-members
      { team-id: team-id, member: tx-sender }
      { joined-at: stacks-block-height, individual-score: u0 }
    )
    
    (map-set user-teams
      { user: tx-sender, challenge-id: (get challenge-id team) }
      { team-id: team-id }
    )
    
    (map-set challenge-participants
      { challenge-id: (get challenge-id team), user: tx-sender }
      { team-id: team-id, score: u0, joined-at: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (update-score (challenge-id uint) (user principal) (new-score uint))
  (let
    (
      (participant (unwrap! (map-get? challenge-participants { challenge-id: challenge-id, user: user }) err-not-found))
      (team-id (get team-id participant))
      (team (unwrap! (map-get? teams { id: team-id }) err-not-found))
      (member (unwrap! (map-get? team-members { team-id: team-id, member: user }) err-not-found))
      (old-score (get individual-score member))
      (score-diff (- new-score old-score))
    )
    (map-set team-members
      { team-id: team-id, member: user }
      (merge member { individual-score: new-score })
    )
    
    (map-set teams
      { id: team-id }
      (merge team { total-score: (+ (get total-score team) score-diff) })
    )
    
    (map-set challenge-participants
      { challenge-id: challenge-id, user: user }
      (merge participant { score: new-score })
    )
    
    (ok true)
  )
)

(define-public (send-notification
    (recipient principal)
    (message (string-utf8 200))
    (notification-type (string-ascii 30))
  )
  (let
    (
      (new-id (+ (var-get notification-id-nonce) u1))
      (user-index (increment-user-notification-count recipient))
    )
    (asserts! (> (len message) u0) err-invalid-input)
    
    (map-set notifications
      { id: new-id }
      {
        recipient: recipient,
        message: message,
        notification-type: notification-type,
        is-read: false,
        created-at: stacks-block-height
      }
    )
    
    (map-set user-notifications
      { user: recipient, index: user-index }
      { notification-id: new-id }
    )
    
    (var-set notification-id-nonce new-id)
    (ok new-id)
  )
)

(define-public (mark-notification-read (notification-id uint))
  (let
    (
      (notification (unwrap! (map-get? notifications { id: notification-id }) err-not-found))
    )
    (asserts! (is-eq (get recipient notification) tx-sender) err-unauthorized)
    
    (map-set notifications
      { id: notification-id }
      (merge notification { is-read: true })
    )
    (ok true)
  )
)

(define-public (end-challenge (challenge-id uint))
  (let
    (
      (challenge (unwrap! (map-get? challenges { id: challenge-id }) err-not-found))
    )
    (asserts! (is-eq (get creator challenge) tx-sender) err-unauthorized)
    
    (map-set challenges
      { id: challenge-id }
      (merge challenge { is-active: false })
    )
    (ok true)
  )
)

