;; title: pizza-fueled-commit-analyzer
;; version: 1.0.0
;; summary: Tracks correlation between pizza consumption and code quality during hackathons
;; description: Analyzes the inverse relationship between time since last pizza slice and coding decisions

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PARTICIPANT-EXISTS (err u101))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u102))
(define-constant ERR-INVALID-QUALITY (err u103))
(define-constant ERR-INVALID-TIMESTAMP (err u104))
(define-constant ERR-INVALID-SLICES (err u105))
(define-constant MAX-QUALITY-SCORE u100)
(define-constant MIN-QUALITY-SCORE u1)
(define-constant MAX-PIZZA-SLICES u50)
(define-constant OPTIMAL-SLICE-RANGE-MIN u2)
(define-constant OPTIMAL-SLICE-RANGE-MAX u4)

;; Data Variables
(define-data-var total-participants uint u0)
(define-data-var total-commits uint u0)
(define-data-var total-pizza-events uint u0)
(define-data-var global-quality-avg uint u50)

;; Data Maps
(define-map participants
  principal
  {
    hackathon-name: (string-ascii 100),
    registration-block: uint,
    total-commits: uint,
    total-pizza-slices: uint,
    avg-quality-score: uint,
    peak-productivity-score: uint,
    low-pizza-badges: uint,
    last-commit-block: uint,
    is-active: bool
  }
)

(define-map pizza-events
  { participant: principal, event-id: uint }
  {
    timestamp-block: uint,
    slice-count: uint,
    pre-consumption-quality: uint,
    post-consumption-quality: uint,
    hunger-level: uint
  }
)

(define-map commit-records
  { participant: principal, commit-id: uint }
  {
    timestamp-block: uint,
    quality-score: uint,
    blocks-since-pizza: uint,
    complexity-metric: uint,
    in-optimal-range: bool
  }
)

(define-map pizza-to-bug-ratio
  principal
  {
    total-bugs: uint,
    bugs-during-optimal: uint,
    bugs-post-optimal: uint,
    ratio-score: uint
  }
)

(define-map participant-badges
  principal
  {
    midnight-coder: bool,
    pizza-champion: bool,
    quality-keeper: bool,
    dedication-master: bool,
    hunger-warrior: bool
  }
)

;; Private Functions
(define-private (calculate-quality-average (old-avg uint) (new-score uint) (commit-count uint))
  (if (is-eq commit-count u0)
    new-score
    (/ (+ (* old-avg (- commit-count u1)) new-score) commit-count)
  )
)

(define-private (is-in-optimal-range (slices uint))
  (and 
    (>= slices OPTIMAL-SLICE-RANGE-MIN)
    (<= slices OPTIMAL-SLICE-RANGE-MAX)
  )
)

(define-private (calculate-pizza-quality-correlation (blocks-since-pizza uint))
  (if (<= blocks-since-pizza u10)
    u90
    (if (<= blocks-since-pizza u50)
      u70
      (if (<= blocks-since-pizza u100)
        u50
        u30
      )
    )
  )
)

(define-private (update-global-stats (quality uint))
  (begin
    (var-set total-commits (+ (var-get total-commits) u1))
    (var-set global-quality-avg 
      (calculate-quality-average 
        (var-get global-quality-avg) 
        quality 
        (var-get total-commits)
      )
    )
    true
  )
)

(define-private (award-badge-if-eligible (participant principal) (quality uint) (blocks-since-pizza uint))
  (let
    (
      (current-badges (default-to 
        { midnight-coder: false, pizza-champion: false, quality-keeper: false, dedication-master: false, hunger-warrior: false }
        (map-get? participant-badges participant)
      ))
    )
    (map-set participant-badges participant
      (merge current-badges
        {
          quality-keeper: (or (get quality-keeper current-badges) (>= quality u85)),
          hunger-warrior: (or (get hunger-warrior current-badges) (>= blocks-since-pizza u100))
        }
      )
    )
  )
)

;; Public Functions
(define-public (register-participant (hackathon-name (string-ascii 100)))
  (let
    (
      (participant tx-sender)
      (existing-participant (map-get? participants participant))
    )
    (asserts! (is-none existing-participant) ERR-PARTICIPANT-EXISTS)
    (map-set participants participant
      {
        hackathon-name: hackathon-name,
        registration-block: stacks-block-height,
        total-commits: u0,
        total-pizza-slices: u0,
        avg-quality-score: u50,
        peak-productivity-score: u0,
        low-pizza-badges: u0,
        last-commit-block: stacks-block-height,
        is-active: true
      }
    )
    (var-set total-participants (+ (var-get total-participants) u1))
    (ok true)
  )
)

(define-public (log-pizza-event (slice-count uint) (hunger-level uint))
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) ERR-PARTICIPANT-NOT-FOUND))
      (event-id (get total-commits participant-data))
    )
    (asserts! (and (> slice-count u0) (<= slice-count MAX-PIZZA-SLICES)) ERR-INVALID-SLICES)
    (asserts! (<= hunger-level u100) ERR-INVALID-QUALITY)
    (map-set pizza-events
      { participant: participant, event-id: event-id }
      {
        timestamp-block: stacks-block-height,
        slice-count: slice-count,
        pre-consumption-quality: u50,
        post-consumption-quality: u75,
        hunger-level: hunger-level
      }
    )
    (map-set participants participant
      (merge participant-data
        {
          total-pizza-slices: (+ (get total-pizza-slices participant-data) slice-count)
        }
      )
    )
    (var-set total-pizza-events (+ (var-get total-pizza-events) u1))
    (if (is-in-optimal-range slice-count)
      (map-set participant-badges participant
        (merge 
          (default-to { midnight-coder: false, pizza-champion: false, quality-keeper: false, dedication-master: false, hunger-warrior: false }
            (map-get? participant-badges participant)
          )
          { pizza-champion: true }
        )
      )
      true
    )
    (ok event-id)
  )
)

(define-public (record-commit (quality-score uint) (complexity uint) (last-pizza-event-block uint))
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) ERR-PARTICIPANT-NOT-FOUND))
      (commit-id (get total-commits participant-data))
      (blocks-since-pizza (- stacks-block-height last-pizza-event-block))
      (in-optimal (is-in-optimal-range (get total-pizza-slices participant-data)))
    )
    (asserts! (get is-active participant-data) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= quality-score MIN-QUALITY-SCORE) (<= quality-score MAX-QUALITY-SCORE)) ERR-INVALID-QUALITY)
    (asserts! (<= last-pizza-event-block stacks-block-height) ERR-INVALID-TIMESTAMP)
    (map-set commit-records
      { participant: participant, commit-id: commit-id }
      {
        timestamp-block: stacks-block-height,
        quality-score: quality-score,
        blocks-since-pizza: blocks-since-pizza,
        complexity-metric: complexity,
        in-optimal-range: in-optimal
      }
    )
    (let
      (
        (new-total-commits (+ commit-id u1))
        (new-avg (calculate-quality-average (get avg-quality-score participant-data) quality-score new-total-commits))
      )
      (map-set participants participant
        (merge participant-data
          {
            total-commits: new-total-commits,
            avg-quality-score: new-avg,
            peak-productivity-score: (if (> quality-score (get peak-productivity-score participant-data))
              quality-score
              (get peak-productivity-score participant-data)
            ),
            last-commit-block: stacks-block-height,
            low-pizza-badges: (if (>= blocks-since-pizza u100)
              (+ (get low-pizza-badges participant-data) u1)
              (get low-pizza-badges participant-data)
            )
          }
        )
      )
      (update-global-stats quality-score)
      (award-badge-if-eligible participant quality-score blocks-since-pizza)
      (ok commit-id)
    )
  )
)

(define-public (update-bug-ratio (bugs-found uint) (was-optimal bool))
  (let
    (
      (participant tx-sender)
      (current-ratio (default-to 
        { total-bugs: u0, bugs-during-optimal: u0, bugs-post-optimal: u0, ratio-score: u100 }
        (map-get? pizza-to-bug-ratio participant)
      ))
    )
    (asserts! (is-some (map-get? participants participant)) ERR-PARTICIPANT-NOT-FOUND)
    (map-set pizza-to-bug-ratio participant
      {
        total-bugs: (+ (get total-bugs current-ratio) bugs-found),
        bugs-during-optimal: (if was-optimal 
          (+ (get bugs-during-optimal current-ratio) bugs-found)
          (get bugs-during-optimal current-ratio)
        ),
        bugs-post-optimal: (if (not was-optimal)
          (+ (get bugs-post-optimal current-ratio) bugs-found)
          (get bugs-post-optimal current-ratio)
        ),
        ratio-score: (if (> (get total-bugs current-ratio) u0)
          (/ (* (get bugs-during-optimal current-ratio) u100) (get total-bugs current-ratio))
          u100
        )
      }
    )
    (ok true)
  )
)

(define-public (deactivate-participant)
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) ERR-PARTICIPANT-NOT-FOUND))
    )
    (map-set participants participant
      (merge participant-data { is-active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-participant-info (participant principal))
  (ok (map-get? participants participant))
)

(define-read-only (get-pizza-event (participant principal) (event-id uint))
  (ok (map-get? pizza-events { participant: participant, event-id: event-id }))
)

(define-read-only (get-commit-record (participant principal) (commit-id uint))
  (ok (map-get? commit-records { participant: participant, commit-id: commit-id }))
)

(define-read-only (get-bug-ratio (participant principal))
  (ok (map-get? pizza-to-bug-ratio participant))
)

(define-read-only (get-participant-badges (participant principal))
  (ok (map-get? participant-badges participant))
)

(define-read-only (get-global-stats)
  (ok {
    total-participants: (var-get total-participants),
    total-commits: (var-get total-commits),
    total-pizza-events: (var-get total-pizza-events),
    global-quality-avg: (var-get global-quality-avg)
  })
)

(define-read-only (calculate-productivity-window (participant principal))
  (match (map-get? participants participant)
    participant-data
      (ok {
        avg-quality: (get avg-quality-score participant-data),
        peak-score: (get peak-productivity-score participant-data),
        total-commits: (get total-commits participant-data),
        efficiency-rating: (if (> (get total-commits participant-data) u0)
          (/ (* (get avg-quality-score participant-data) u100) MAX-QUALITY-SCORE)
          u0
        )
      })
    ERR-PARTICIPANT-NOT-FOUND
  )
)

(define-read-only (get-correlation-score (blocks-since-pizza uint))
  (ok (calculate-pizza-quality-correlation blocks-since-pizza))
)
