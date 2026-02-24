;; title: post-event-motivation-decay-tracker
;; version: 1.0.0
;; summary: Measures post-hackathon enthusiasm decay from 100% to 0% by Tuesday
;; description: Tracks the inevitable motivation drop-off after hackathon closing ceremonies

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PARTICIPANT-EXISTS (err u201))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u202))
(define-constant ERR-INVALID-MOTIVATION (err u203))
(define-constant ERR-EVENT-NOT-STARTED (err u204))
(define-constant ERR-CHECKPOINT-TOO-SOON (err u205))
(define-constant ERR-ALREADY-AWARDED (err u206))
(define-constant MAX-MOTIVATION u100)
(define-constant MIN-MOTIVATION u0)
(define-constant INITIAL-ENTHUSIASM u100)
(define-constant CHECKPOINT-MIN-INTERVAL u144)
(define-constant SURVIVAL-THRESHOLD-72H u432)
(define-constant SURVIVAL-THRESHOLD-1WEEK u1008)
(define-constant REALITY-CHECK-THRESHOLD u3)

;; Data Variables
(define-data-var total-participants uint u0)
(define-data-var total-events uint u0)
(define-data-var average-decay-rate uint u0)
(define-data-var total-survivors-72h uint u0)
(define-data-var total-survivors-1week uint u0)

;; Data Maps
(define-map participants
  principal
  {
    event-name: (string-ascii 100),
    event-end-block: uint,
    initial-enthusiasm: uint,
    current-motivation: uint,
    total-checkpoints: uint,
    last-checkpoint-block: uint,
    decay-coefficient: uint,
    reached-zero: bool,
    blocks-to-zero: uint
  }
)

(define-map motivation-checkpoints
  { participant: principal, checkpoint-id: uint }
  {
    timestamp-block: uint,
    motivation-level: uint,
    days-since-event: uint,
    repo-activity-count: uint,
    reality-check-status: bool,
    decay-rate: uint
  }
)

(define-map promised-vs-actual
  principal
  {
    promised-features: uint,
    implemented-features: uint,
    promise-ratio: uint,
    honesty-score: uint
  }
)

(define-map survival-badges
  principal
  {
    survived-72h: bool,
    survived-1week: bool,
    still-active-1month: bool,
    honesty-badge: bool,
    reality-champion: bool
  }
)

(define-map decay-statistics
  principal
  {
    fastest-decay-rate: uint,
    slowest-decay-rate: uint,
    average-daily-drop: uint,
    total-repo-commits: uint,
    last-activity-block: uint
  }
)

;; Private Functions
(define-private (calculate-decay-rate (current-motivation uint) (previous-motivation uint) (blocks-elapsed uint))
  (if (and (> blocks-elapsed u0) (> previous-motivation current-motivation))
    (/ (* (- previous-motivation current-motivation) u1000) blocks-elapsed)
    u0
  )
)

(define-private (calculate-days-since-event (event-end-block uint) (current-block uint))
  (/ (- current-block event-end-block) u144)
)

(define-private (is-reality-check-triggered (motivation uint) (checkpoints uint))
  (and 
    (<= motivation u20)
    (>= checkpoints REALITY-CHECK-THRESHOLD)
  )
)

(define-private (calculate-honesty-score (promised uint) (implemented uint))
  (if (is-eq promised u0)
    u100
    (/ (* implemented u100) promised)
  )
)

(define-private (update-global-decay-stats (decay-rate uint))
  (let
    (
      (current-avg (var-get average-decay-rate))
      (total-parts (var-get total-participants))
    )
    (var-set average-decay-rate
      (if (> total-parts u0)
        (/ (+ (* current-avg (- total-parts u1)) decay-rate) total-parts)
        decay-rate
      )
    )
  )
)

(define-private (award-survival-badges (participant principal) (blocks-since-event uint) (motivation uint))
  (let
    (
      (current-badges (default-to
        { survived-72h: false, survived-1week: false, still-active-1month: false, honesty-badge: false, reality-champion: false }
        (map-get? survival-badges participant)
      ))
    )
    (map-set survival-badges participant
      (merge current-badges
        {
          survived-72h: (or (get survived-72h current-badges) 
            (and (>= blocks-since-event SURVIVAL-THRESHOLD-72H) (> motivation u0))
          ),
          survived-1week: (or (get survived-1week current-badges)
            (and (>= blocks-since-event SURVIVAL-THRESHOLD-1WEEK) (> motivation u0))
          ),
          reality-champion: (or (get reality-champion current-badges) (>= motivation u80))
        }
      )
    )
    (if (and (>= blocks-since-event SURVIVAL-THRESHOLD-72H) (> motivation u0))
      (var-set total-survivors-72h (+ (var-get total-survivors-72h) u1))
      true
    )
    (if (and (>= blocks-since-event SURVIVAL-THRESHOLD-1WEEK) (> motivation u0))
      (var-set total-survivors-1week (+ (var-get total-survivors-1week) u1))
      true
    )
  )
)

;; Public Functions
(define-public (register-event-completion (event-name (string-ascii 100)) (initial-enthusiasm uint))
  (let
    (
      (participant tx-sender)
      (existing-participant (map-get? participants participant))
    )
    (asserts! (is-none existing-participant) ERR-PARTICIPANT-EXISTS)
    (asserts! (<= initial-enthusiasm MAX-MOTIVATION) ERR-INVALID-MOTIVATION)
    (map-set participants participant
      {
        event-name: event-name,
        event-end-block: stacks-block-height,
        initial-enthusiasm: initial-enthusiasm,
        current-motivation: initial-enthusiasm,
        total-checkpoints: u0,
        last-checkpoint-block: stacks-block-height,
        decay-coefficient: u0,
        reached-zero: false,
        blocks-to-zero: u0
      }
    )
    (var-set total-participants (+ (var-get total-participants) u1))
    (var-set total-events (+ (var-get total-events) u1))
    (ok true)
  )
)

(define-public (record-motivation-checkpoint (current-motivation uint) (repo-activity uint))
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) ERR-PARTICIPANT-NOT-FOUND))
      (checkpoint-id (get total-checkpoints participant-data))
      (blocks-since-last (- stacks-block-height (get last-checkpoint-block participant-data)))
      (days-since-event (calculate-days-since-event (get event-end-block participant-data) stacks-block-height))
    )
    (asserts! (<= current-motivation MAX-MOTIVATION) ERR-INVALID-MOTIVATION)
    (asserts! (>= blocks-since-last CHECKPOINT-MIN-INTERVAL) ERR-CHECKPOINT-TOO-SOON)
    (let
      (
        (decay-rate (calculate-decay-rate 
          current-motivation 
          (get current-motivation participant-data) 
          blocks-since-last
        ))
        (reality-check (is-reality-check-triggered current-motivation checkpoint-id))
      )
      (map-set motivation-checkpoints
        { participant: participant, checkpoint-id: checkpoint-id }
        {
          timestamp-block: stacks-block-height,
          motivation-level: current-motivation,
          days-since-event: days-since-event,
          repo-activity-count: repo-activity,
          reality-check-status: reality-check,
          decay-rate: decay-rate
        }
      )
      (map-set participants participant
        (merge participant-data
          {
            current-motivation: current-motivation,
            total-checkpoints: (+ checkpoint-id u1),
            last-checkpoint-block: stacks-block-height,
            decay-coefficient: decay-rate,
            reached-zero: (is-eq current-motivation u0),
            blocks-to-zero: (if (is-eq current-motivation u0)
              (- stacks-block-height (get event-end-block participant-data))
              (get blocks-to-zero participant-data)
            )
          }
        )
      )
      (update-global-decay-stats decay-rate)
      (let
        (
          (current-stats (default-to
            { fastest-decay-rate: u0, slowest-decay-rate: u0, average-daily-drop: u0, total-repo-commits: u0, last-activity-block: u0 }
            (map-get? decay-statistics participant)
          ))
        )
        (map-set decay-statistics participant
          {
            fastest-decay-rate: (if (> decay-rate (get fastest-decay-rate current-stats))
              decay-rate
              (get fastest-decay-rate current-stats)
            ),
            slowest-decay-rate: (if (and (> (get slowest-decay-rate current-stats) u0) (< decay-rate (get slowest-decay-rate current-stats)))
              decay-rate
              (if (is-eq (get slowest-decay-rate current-stats) u0)
                decay-rate
                (get slowest-decay-rate current-stats)
              )
            ),
            average-daily-drop: (/ (* decay-rate u144) u1000),
            total-repo-commits: (+ (get total-repo-commits current-stats) repo-activity),
            last-activity-block: stacks-block-height
          }
        )
      )
      (award-survival-badges 
        participant 
        (- stacks-block-height (get event-end-block participant-data)) 
        current-motivation
      )
      (ok checkpoint-id)
    )
  )
)

(define-public (record-promise-vs-actual (promised uint) (implemented uint))
  (let
    (
      (participant tx-sender)
      (honesty (calculate-honesty-score promised implemented))
    )
    (asserts! (is-some (map-get? participants participant)) ERR-PARTICIPANT-NOT-FOUND)
    (map-set promised-vs-actual participant
      {
        promised-features: promised,
        implemented-features: implemented,
        promise-ratio: (if (> promised u0) (/ (* implemented u100) promised) u0),
        honesty-score: honesty
      }
    )
    (if (>= honesty u80)
      (map-set survival-badges participant
        (merge 
          (default-to { survived-72h: false, survived-1week: false, still-active-1month: false, honesty-badge: false, reality-champion: false }
            (map-get? survival-badges participant)
          )
          { honesty-badge: true }
        )
      )
      true
    )
    (ok honesty)
  )
)

(define-public (award-longterm-survival-badge)
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) ERR-PARTICIPANT-NOT-FOUND))
      (blocks-since-event (- stacks-block-height (get event-end-block participant-data)))
      (current-badges (unwrap! (map-get? survival-badges participant) ERR-NOT-AUTHORIZED))
    )
    (asserts! (>= blocks-since-event (* u144 u30)) ERR-NOT-AUTHORIZED)
    (asserts! (> (get current-motivation participant-data) u0) ERR-NOT-AUTHORIZED)
    (asserts! (not (get still-active-1month current-badges)) ERR-ALREADY-AWARDED)
    (map-set survival-badges participant
      (merge current-badges { still-active-1month: true })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-participant-status (participant principal))
  (ok (map-get? participants participant))
)

(define-read-only (get-motivation-checkpoint (participant principal) (checkpoint-id uint))
  (ok (map-get? motivation-checkpoints { participant: participant, checkpoint-id: checkpoint-id }))
)

(define-read-only (get-promise-tracking (participant principal))
  (ok (map-get? promised-vs-actual participant))
)

(define-read-only (get-survival-badges (participant principal))
  (ok (map-get? survival-badges participant))
)

(define-read-only (get-decay-statistics (participant principal))
  (ok (map-get? decay-statistics participant))
)

(define-read-only (get-global-statistics)
  (ok {
    total-participants: (var-get total-participants),
    total-events: (var-get total-events),
    average-decay-rate: (var-get average-decay-rate),
    total-survivors-72h: (var-get total-survivors-72h),
    total-survivors-1week: (var-get total-survivors-1week)
  })
)

(define-read-only (calculate-decay-curve (participant principal))
  (match (map-get? participants participant)
    participant-data
      (let
        (
          (blocks-elapsed (- stacks-block-height (get event-end-block participant-data)))
          (current-motivation (get current-motivation participant-data))
          (initial-enthusiasm (get initial-enthusiasm participant-data))
        )
        (ok {
          initial-value: initial-enthusiasm,
          current-value: current-motivation,
          total-decay: (- initial-enthusiasm current-motivation),
          decay-percentage: (if (> initial-enthusiasm u0)
            (/ (* (- initial-enthusiasm current-motivation) u100) initial-enthusiasm)
            u0
          ),
          blocks-elapsed: blocks-elapsed,
          projected-zero-block: (if (and (> (get decay-coefficient participant-data) u0) (> current-motivation u0))
            (+ stacks-block-height (/ (* current-motivation u1000) (get decay-coefficient participant-data)))
            u0
          )
        })
      )
    ERR-PARTICIPANT-NOT-FOUND
  )
)

(define-read-only (get-survival-rate)
  (let
    (
      (total (var-get total-participants))
      (survivors-72h (var-get total-survivors-72h))
      (survivors-1week (var-get total-survivors-1week))
    )
    (ok {
      survival-rate-72h: (if (> total u0) (/ (* survivors-72h u100) total) u0),
      survival-rate-1week: (if (> total u0) (/ (* survivors-1week u100) total) u0),
      dropout-rate: (if (> total u0) (/ (* (- total survivors-1week) u100) total) u0)
    })
  )
)

(define-read-only (predict-motivation-tuesday (participant principal) (current-day uint))
  (match (map-get? participants participant)
    participant-data
      (let
        (
          (decay-rate (get decay-coefficient participant-data))
          (current-motivation (get current-motivation participant-data))
          (blocks-to-tuesday (* (- u2 current-day) u144))
        )
        (ok {
          current-motivation: current-motivation,
          predicted-tuesday: (if (<= (* decay-rate blocks-to-tuesday) (* current-motivation u1000))
            (- current-motivation (/ (* decay-rate blocks-to-tuesday) u1000))
            u0
          ),
          will-reach-zero: (> (* decay-rate blocks-to-tuesday) (* current-motivation u1000))
        })
      )
    ERR-PARTICIPANT-NOT-FOUND
  )
)
