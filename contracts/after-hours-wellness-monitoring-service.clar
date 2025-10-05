;; after-hours-wellness-monitoring-service
;; Tracks your relaxation KPIs and generates performance reviews for your downtime

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant MAX-WELLNESS-SCORE u100)
(define-constant MIN-WELLNESS-SCORE u0)
(define-constant WELLNESS-REWARD-AMOUNT u1000000) ;; 1 STX in microSTX
(define-constant BURNOUT-THRESHOLD u20)
(define-constant OPTIMAL-WELLNESS-THRESHOLD u80)

;; data vars
(define-data-var total-users uint u0)
(define-data-var total-wellness-sessions uint u0)
(define-data-var contract-balance uint u0)
(define-data-var global-average-wellness uint u50)

;; data maps
(define-map user-wellness-profiles
  principal
  {
    wellness-score: uint,
    total-relaxation-minutes: uint,
    streak-days: uint,
    last-activity-block: uint,
    performance-tier: (string-ascii 20),
    total-rewards-earned: uint,
    is-active: bool,
    registration-block: uint
  }
)

(define-map wellness-activities
  { user: principal, session-id: uint }
  {
    activity-type: (string-ascii 50),
    duration-minutes: uint,
    intensity-level: uint,
    wellness-impact-score: uint,
    timestamp-block: uint,
    location: (string-ascii 100),
    notes: (string-ascii 200)
  }
)

(define-map daily-wellness-reports
  { user: principal, date-block: uint }
  {
    morning-wellness-score: uint,
    evening-wellness-score: uint,
    total-relaxation-time: uint,
    stress-level: uint,
    sleep-quality: uint,
    activities-completed: uint,
    daily-improvement: int
  }
)

(define-map wellness-milestones
  { user: principal, milestone-id: uint }
  {
    milestone-name: (string-ascii 100),
    target-value: uint,
    current-progress: uint,
    completion-status: bool,
    reward-amount: uint,
    completion-block: uint
  }
)

(define-map performance-reviews
  { user: principal, review-period: uint }
  {
    review-title: (string-ascii 100),
    wellness-score-avg: uint,
    total-activities: uint,
    improvement-areas: (string-ascii 200),
    achievements: (string-ascii 200),
    next-goals: (string-ascii 200),
    reviewer-rating: uint,
    generated-block: uint
  }
)

;; public functions
(define-public (register-user)
  (let (
    (caller tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-none (map-get? user-wellness-profiles caller)) ERR-INVALID-INPUT)
    (map-set user-wellness-profiles caller {
      wellness-score: u50,
      total-relaxation-minutes: u0,
      streak-days: u0,
      last-activity-block: current-block,
      performance-tier: "Beginner",
      total-rewards-earned: u0,
      is-active: true,
      registration-block: current-block
    })
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (log-wellness-activity (activity-type (string-ascii 50)) (duration uint) (intensity uint) (location (string-ascii 100)) (notes (string-ascii 200)))
  (let (
    (caller tx-sender)
    (session-id (var-get total-wellness-sessions))
    (wellness-impact (calculate-wellness-impact duration intensity))
    (user-profile (unwrap! (map-get? user-wellness-profiles caller) ERR-NOT-FOUND))
  )
    (asserts! (> duration u0) ERR-INVALID-INPUT)
    (asserts! (and (>= intensity u1) (<= intensity u10)) ERR-INVALID-INPUT)
    
    ;; Record the activity
    (map-set wellness-activities
      { user: caller, session-id: session-id }
      {
        activity-type: activity-type,
        duration-minutes: duration,
        intensity-level: intensity,
        wellness-impact-score: wellness-impact,
        timestamp-block: stacks-block-height,
        location: location,
        notes: notes
      }
    )
    
    ;; Update user profile
    (map-set user-wellness-profiles caller
      (merge user-profile {
        total-relaxation-minutes: (+ (get total-relaxation-minutes user-profile) duration),
        last-activity-block: stacks-block-height,
        wellness-score: (if (> (+ (get wellness-score user-profile) wellness-impact) MAX-WELLNESS-SCORE) MAX-WELLNESS-SCORE (+ (get wellness-score user-profile) wellness-impact))
      })
    )
    
    (var-set total-wellness-sessions (+ session-id u1))
    (ok session-id)
  )
)

(define-public (generate-daily-report (morning-score uint) (evening-score uint) (stress-level uint) (sleep-quality uint))
  (let (
    (caller tx-sender)
    (date-block stacks-block-height)
    (user-profile (unwrap! (map-get? user-wellness-profiles caller) ERR-NOT-FOUND))
    (daily-improvement (- (to-int evening-score) (to-int morning-score)))
  )
    (asserts! (and (<= morning-score MAX-WELLNESS-SCORE) (<= evening-score MAX-WELLNESS-SCORE)) ERR-INVALID-INPUT)
    (asserts! (and (<= stress-level u10) (<= sleep-quality u10)) ERR-INVALID-INPUT)
    
    (map-set daily-wellness-reports
      { user: caller, date-block: date-block }
      {
        morning-wellness-score: morning-score,
        evening-wellness-score: evening-score,
        total-relaxation-time: (get total-relaxation-minutes user-profile),
        stress-level: stress-level,
        sleep-quality: sleep-quality,
        activities-completed: (count-user-activities caller),
        daily-improvement: daily-improvement
      }
    )
    
    ;; Update streak if improved
    (if (> daily-improvement 0)
      (map-set user-wellness-profiles caller
        (merge user-profile {
          streak-days: (+ (get streak-days user-profile) u1)
        })
      )
      true
    )
    
    (ok true)
  )
)

(define-public (claim-wellness-reward)
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? user-wellness-profiles caller) ERR-NOT-FOUND))
    (wellness-score (get wellness-score user-profile))
  )
    (asserts! (>= wellness-score OPTIMAL-WELLNESS-THRESHOLD) ERR-INVALID-INPUT)
    (asserts! (>= (var-get contract-balance) WELLNESS-REWARD-AMOUNT) ERR-INSUFFICIENT-BALANCE)
    
    ;; Transfer reward to user
    (try! (stx-transfer? WELLNESS-REWARD-AMOUNT (as-contract tx-sender) caller))
    
    ;; Update user profile
    (map-set user-wellness-profiles caller
      (merge user-profile {
        total-rewards-earned: (+ (get total-rewards-earned user-profile) WELLNESS-REWARD-AMOUNT),
        wellness-score: (if (< (- wellness-score u10) MIN-WELLNESS-SCORE) MIN-WELLNESS-SCORE (- wellness-score u10)) ;; Reset some score after claiming
      })
    )
    
    (var-set contract-balance (- (var-get contract-balance) WELLNESS-REWARD-AMOUNT))
    (ok WELLNESS-REWARD-AMOUNT)
  )
)

(define-public (generate-performance-review (review-period uint))
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? user-wellness-profiles caller) ERR-NOT-FOUND))
    (wellness-avg (get wellness-score user-profile))
    (performance-tier (determine-performance-tier wellness-avg))
    (activities-count (count-user-activities caller))
  )
    (map-set performance-reviews
      { user: caller, review-period: review-period }
      {
        review-title: "Wellness Performance Assessment",
        wellness-score-avg: wellness-avg,
        total-activities: activities-count,
        improvement-areas: (get-improvement-suggestions wellness-avg),
        achievements: (get-achievements-summary user-profile),
        next-goals: (get-next-goals wellness-avg),
        reviewer-rating: (calculate-reviewer-rating wellness-avg activities-count),
        generated-block: stacks-block-height
      }
    )
    
    ;; Update user performance tier
    (map-set user-wellness-profiles caller
      (merge user-profile { performance-tier: performance-tier })
    )
    
    (ok true)
  )
)

;; read only functions
(define-read-only (get-user-profile (user principal))
  (map-get? user-wellness-profiles user)
)

(define-read-only (get-wellness-activity (user principal) (session-id uint))
  (map-get? wellness-activities { user: user, session-id: session-id })
)

(define-read-only (get-daily-report (user principal) (date-block uint))
  (map-get? daily-wellness-reports { user: user, date-block: date-block })
)

(define-read-only (get-performance-review (user principal) (review-period uint))
  (map-get? performance-reviews { user: user, review-period: review-period })
)

(define-read-only (get-wellness-statistics)
  {
    total-users: (var-get total-users),
    total-sessions: (var-get total-wellness-sessions),
    global-average: (var-get global-average-wellness),
    contract-balance: (var-get contract-balance)
  }
)

;; private functions
(define-private (calculate-wellness-impact (duration uint) (intensity uint))
  (let (
    (base-impact (* duration intensity))
    (bonus (if (> duration u60) u10 u0))
    (calculated-impact (/ (+ base-impact bonus) u10))
  )
    (if (> calculated-impact u25) u25 calculated-impact)
  )
)

(define-private (count-user-activities (user principal))
  ;; Simplified count - in production would iterate through sessions
  (/ (default-to u0 (get total-relaxation-minutes (map-get? user-wellness-profiles user))) u30)
)

(define-private (determine-performance-tier (wellness-score uint))
  (if (>= wellness-score u90)
    "Expert"
    (if (>= wellness-score u70)
      "Advanced"
      (if (>= wellness-score u50)
        "Intermediate"
        "Beginner"
      )
    )
  )
)

(define-private (get-improvement-suggestions (wellness-score uint))
  (if (< wellness-score BURNOUT-THRESHOLD)
    "Focus on basic relaxation techniques and consistent sleep schedule"
    (if (< wellness-score u60)
      "Incorporate meditation and moderate physical activity"
      "Maintain current practices and explore advanced mindfulness techniques"
    )
  )
)

(define-private (get-achievements-summary (user-profile (tuple (wellness-score uint) (total-relaxation-minutes uint) (streak-days uint) (last-activity-block uint) (performance-tier (string-ascii 20)) (total-rewards-earned uint) (is-active bool) (registration-block uint))))
  (let (
    (streak (get streak-days user-profile))
    (total-time (get total-relaxation-minutes user-profile))
  )
    (if (> streak u30)
      "30-day wellness streak achieved! Outstanding commitment to wellbeing"
      (if (> total-time u1000)
        "Over 1000 minutes of relaxation logged - excellent progress!"
        "Building healthy wellness habits - keep up the good work!"
      )
    )
  )
)

(define-private (get-next-goals (wellness-score uint))
  (if (< wellness-score u50)
    "Reach 50+ wellness score through consistent daily activities"
    (if (< wellness-score OPTIMAL-WELLNESS-THRESHOLD)
      "Achieve optimal wellness threshold of 80+ for reward eligibility"
      "Maintain optimal wellness and mentor others in their journey"
    )
  )
)

(define-private (calculate-reviewer-rating (wellness-score uint) (activities-count uint))
  (let (
    (score-weight (* wellness-score u60))
    (activity-weight (* activities-count u40))
  )
    (let ((rating (/ (+ score-weight activity-weight) u100)))
      (if (> rating u100) u100 rating)
    )
  )
)

