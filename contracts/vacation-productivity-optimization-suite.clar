;; vacation-productivity-optimization-suite
;; Maximizes the ROI of your time off with efficiency-focused leisure activities

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-UNAUTHORIZED (err u202))
(define-constant ERR-INSUFFICIENT-FUNDS (err u203))
(define-constant MAX-ROI-SCORE u1000)
(define-constant MIN-VACATION-DAYS u1)
(define-constant MAX-VACATION-DAYS u365)
(define-constant OPTIMAL-ROI-THRESHOLD u750)
(define-constant PRODUCTIVITY-BONUS u500000)

;; data vars
(define-data-var total-vacation-plans uint u0)
(define-data-var total-users-registered uint u0)
(define-data-var global-average-roi uint u500)
(define-data-var contract-funds uint u0)

;; data maps
(define-map vacation-profiles
  principal
  {
    user-tier: (string-ascii 20),
    total-vacation-days: uint,
    average-roi-score: uint,
    total-plans-created: uint,
    lifetime-productivity-gain: uint,
    registration-block: uint,
    last-optimization-block: uint,
    is-premium-member: bool
  }
)

(define-map vacation-plans
  { user: principal, plan-id: uint }
  {
    destination: (string-ascii 100),
    duration-days: uint,
    activity-types: (list 10 (string-ascii 50)),
    estimated-roi: uint,
    actual-roi: uint,
    budget-allocated: uint,
    productivity-goals: (string-ascii 200),
    efficiency-metrics: (string-ascii 200),
    plan-status: (string-ascii 20),
    created-block: uint,
    completion-block: uint
  }
)

(define-map roi-calculations
  { user: principal, calculation-id: uint }
  {
    activity-name: (string-ascii 100),
    time-invested: uint,
    energy-cost: uint,
    learning-value: uint,
    network-expansion: uint,
    stress-reduction: uint,
    creativity-boost: uint,
    total-roi-score: uint,
    calculation-timestamp: uint
  }
)

(define-map productivity-reports
  { user: principal, report-period: uint }
  {
    report-title: (string-ascii 100),
    vacation-efficiency: uint,
    time-optimization-score: uint,
    activity-diversity: uint,
    roi-consistency: uint,
    improvement-recommendations: (string-ascii 300),
    next-optimization-targets: (string-ascii 200),
    generated-block: uint
  }
)

(define-map optimization-algorithms
  { user: principal, algorithm-id: uint }
  {
    algorithm-name: (string-ascii 100),
    optimization-type: (string-ascii 50),
    input-parameters: (string-ascii 200),
    output-recommendations: (string-ascii 300),
    confidence-score: uint,
    execution-priority: uint,
    created-block: uint
  }
)

;; public functions
(define-public (register-vacation-optimizer)
  (let (
    (caller tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-none (map-get? vacation-profiles caller)) ERR-INVALID-INPUT)
    (map-set vacation-profiles caller {
      user-tier: "Novice",
      total-vacation-days: u0,
      average-roi-score: u0,
      total-plans-created: u0,
      lifetime-productivity-gain: u0,
      registration-block: current-block,
      last-optimization-block: current-block,
      is-premium-member: false
    })
    (var-set total-users-registered (+ (var-get total-users-registered) u1))
    (ok true)
  )
)

(define-public (create-vacation-plan (destination (string-ascii 100)) (duration uint) (budget uint) (goals (string-ascii 200)))
  (let (
    (caller tx-sender)
    (plan-id (var-get total-vacation-plans))
    (user-profile (unwrap! (map-get? vacation-profiles caller) ERR-NOT-FOUND))
    (estimated-roi (calculate-estimated-roi duration budget))
  )
    (asserts! (and (>= duration MIN-VACATION-DAYS) (<= duration MAX-VACATION-DAYS)) ERR-INVALID-INPUT)
    (asserts! (> budget u0) ERR-INVALID-INPUT)
    
    (map-set vacation-plans
      { user: caller, plan-id: plan-id }
      {
        destination: destination,
        duration-days: duration,
        activity-types: (list),
        estimated-roi: estimated-roi,
        actual-roi: u0,
        budget-allocated: budget,
        productivity-goals: goals,
        efficiency-metrics: "Pending calculation",
        plan-status: "Active",
        created-block: stacks-block-height,
        completion-block: u0
      }
    )
    
    (map-set vacation-profiles caller
      (merge user-profile {
        total-plans-created: (+ (get total-plans-created user-profile) u1),
        last-optimization-block: stacks-block-height
      })
    )
    
    (var-set total-vacation-plans (+ plan-id u1))
    (ok plan-id)
  )
)

(define-public (calculate-activity-roi (activity (string-ascii 100)) (time-spent uint) (energy-cost uint) (learning-gain uint) (network-value uint))
  (let (
    (caller tx-sender)
    (calc-id (+ (var-get total-vacation-plans) (var-get total-users-registered)))
    (stress-reduction (calculate-stress-reduction time-spent energy-cost))
    (creativity-boost (calculate-creativity-impact learning-gain network-value))
    (total-roi (calculate-total-roi time-spent energy-cost learning-gain network-value stress-reduction creativity-boost))
  )
    (asserts! (> time-spent u0) ERR-INVALID-INPUT)
    (asserts! (<= energy-cost u10) ERR-INVALID-INPUT)
    
    (map-set roi-calculations
      { user: caller, calculation-id: calc-id }
      {
        activity-name: activity,
        time-invested: time-spent,
        energy-cost: energy-cost,
        learning-value: learning-gain,
        network-expansion: network-value,
        stress-reduction: stress-reduction,
        creativity-boost: creativity-boost,
        total-roi-score: total-roi,
        calculation-timestamp: stacks-block-height
      }
    )
    
    (ok total-roi)
  )
)

(define-public (generate-optimization-report (report-period uint))
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? vacation-profiles caller) ERR-NOT-FOUND))
    (efficiency-score (calculate-vacation-efficiency caller))
    (optimization-score (calculate-time-optimization caller))
    (diversity-score (calculate-activity-diversity caller))
  )
    (map-set productivity-reports
      { user: caller, report-period: report-period }
      {
        report-title: "Vacation Productivity Analysis",
        vacation-efficiency: efficiency-score,
        time-optimization-score: optimization-score,
        activity-diversity: diversity-score,
        roi-consistency: (get average-roi-score user-profile),
        improvement-recommendations: (generate-improvement-suggestions efficiency-score),
        next-optimization-targets: (generate-optimization-targets optimization-score),
        generated-block: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (claim-productivity-bonus)
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? vacation-profiles caller) ERR-NOT-FOUND))
    (avg-roi (get average-roi-score user-profile))
  )
    (asserts! (>= avg-roi OPTIMAL-ROI-THRESHOLD) ERR-INVALID-INPUT)
    (asserts! (>= (var-get contract-funds) PRODUCTIVITY-BONUS) ERR-INSUFFICIENT-FUNDS)
    
    (try! (stx-transfer? PRODUCTIVITY-BONUS (as-contract tx-sender) caller))
    
    (map-set vacation-profiles caller
      (merge user-profile {
        lifetime-productivity-gain: (+ (get lifetime-productivity-gain user-profile) PRODUCTIVITY-BONUS),
        user-tier: (upgrade-user-tier avg-roi)
      })
    )
    
    (var-set contract-funds (- (var-get contract-funds) PRODUCTIVITY-BONUS))
    (ok PRODUCTIVITY-BONUS)
  )
)

;; read only functions
(define-read-only (get-vacation-profile (user principal))
  (map-get? vacation-profiles user)
)

(define-read-only (get-vacation-plan (user principal) (plan-id uint))
  (map-get? vacation-plans { user: user, plan-id: plan-id })
)

(define-read-only (get-roi-calculation (user principal) (calc-id uint))
  (map-get? roi-calculations { user: user, calculation-id: calc-id })
)

(define-read-only (get-productivity-report (user principal) (period uint))
  (map-get? productivity-reports { user: user, report-period: period })
)

(define-read-only (get-optimization-statistics)
  {
    total-plans: (var-get total-vacation-plans),
    total-users: (var-get total-users-registered),
    global-roi-average: (var-get global-average-roi),
    available-funds: (var-get contract-funds)
  }
)

;; private functions
(define-private (calculate-estimated-roi (duration uint) (budget uint))
  (let (
    (duration-factor (* duration u50))
    (budget-efficiency (/ budget u1000))
  )
    (let ((calculated-roi (+ duration-factor budget-efficiency)))
      (if (> calculated-roi MAX-ROI-SCORE) MAX-ROI-SCORE calculated-roi)
    )
  )
)

(define-private (calculate-stress-reduction (time-spent uint) (energy-cost uint))
  (let (
    (base-reduction (* time-spent u10))
    (energy-penalty (* energy-cost u5))
  )
    (if (> base-reduction energy-penalty)
      (- base-reduction energy-penalty)
      u0
    )
  )
)

(define-private (calculate-creativity-impact (learning uint) (networking uint))
  (* (+ learning networking) u15)
)

(define-private (calculate-total-roi (time uint) (energy uint) (learning uint) (network uint) (stress uint) (creativity uint))
  (let (
    (positive-factors (+ learning network stress creativity))
    (time-efficiency (/ positive-factors (if (> time u1) time u1)))
    (energy-efficiency (- u100 (* energy u10)))
    (total-roi (+ time-efficiency energy-efficiency))
  )
    (if (> total-roi MAX-ROI-SCORE) MAX-ROI-SCORE total-roi)
  )
)

(define-private (calculate-vacation-efficiency (user principal))
  (default-to u0 (get total-vacation-days (map-get? vacation-profiles user)))
)

(define-private (calculate-time-optimization (user principal))
  (default-to u0 (get average-roi-score (map-get? vacation-profiles user)))
)

(define-private (calculate-activity-diversity (user principal))
  (default-to u0 (get total-plans-created (map-get? vacation-profiles user)))
)

(define-private (generate-improvement-suggestions (efficiency uint))
  (if (< efficiency u300)
    "Focus on high-impact activities and reduce time wastage during vacations"
    (if (< efficiency u600)
      "Optimize activity selection and increase learning-focused experiences"
      "Excellent efficiency! Consider mentoring others and exploring advanced optimization techniques"
    )
  )
)

(define-private (generate-optimization-targets (optimization-score uint))
  (if (< optimization-score u400)
    "Target 50% improvement in time utilization and activity ROI"
    (if (< optimization-score u700)
      "Focus on achieving consistent 750+ ROI scores across all activities"
      "Maintain excellence and explore innovative vacation optimization strategies"
    )
  )
)

(define-private (upgrade-user-tier (roi-score uint))
  (if (>= roi-score u900)
    "Master"
    (if (>= roi-score u700)
      "Expert"
      (if (>= roi-score u400)
        "Advanced"
        "Novice"
      )
    )
  )
)

