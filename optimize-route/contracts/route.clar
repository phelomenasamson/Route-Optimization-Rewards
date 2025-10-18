;; Route Optimization Rewards Smart Contract
;; Rewards users for optimizing delivery/travel routes

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PARAMS (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_ROUTE_NOT_COMPLETED (err u105))
(define-constant ERR_ALREADY_CLAIMED (err u106))
(define-constant ERR_ROUTE_EXPIRED (err u107))

;; Data Variables
(define-data-var reward-pool uint u0)
(define-data-var min-efficiency-score uint u70)
(define-data-var base-reward uint u100)
(define-data-var total-routes-optimized uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map routes
  { route-id: uint }
  {
    driver: principal,
    start-point: (string-ascii 50),
    end-point: (string-ascii 50),
    distance: uint,
    estimated-time: uint,
    actual-time: uint,
    efficiency-score: uint,
    reward-amount: uint,
    completed: bool,
    claimed: bool,
    timestamp: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-routes: uint,
    total-rewards: uint,
    avg-efficiency: uint,
    reputation-score: uint
  }
)

(define-map route-verifiers
  { verifier: principal }
  { active: bool, verified-count: uint }
)

;; Private Functions
(define-private (calculate-reward (efficiency uint) (distance uint))
  (let (
    (base (var-get base-reward))
    (efficiency-multiplier (/ efficiency u50))
    (distance-bonus (/ distance u10))
  )
    (+ base (* efficiency-multiplier distance-bonus))
  )
)

(define-private (update-user-stats (user principal) (efficiency uint) (reward uint))
  (let (
    (current-stats (default-to 
      { total-routes: u0, total-rewards: u0, avg-efficiency: u0, reputation-score: u0 }
      (map-get? user-stats { user: user })
    ))
    (new-total-routes (+ (get total-routes current-stats) u1))
    (new-total-rewards (+ (get total-rewards current-stats) reward))
    (new-avg-efficiency (/ (+ (* (get avg-efficiency current-stats) (get total-routes current-stats)) efficiency) new-total-routes))
    (new-reputation (+ (get reputation-score current-stats) (if (>= efficiency u90) u10 u5)))
  )
    (map-set user-stats { user: user }
      {
        total-routes: new-total-routes,
        total-rewards: new-total-rewards,
        avg-efficiency: new-avg-efficiency,
        reputation-score: new-reputation
      }
    )
  )
)

;; Public Functions - Route Management
(define-public (register-route (route-id uint) (start (string-ascii 50)) (end (string-ascii 50)) 
                                (distance uint) (estimated-time uint))
  (begin
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? routes { route-id: route-id })) ERR_ALREADY_EXISTS)
    (asserts! (and (> distance u0) (> estimated-time u0)) ERR_INVALID_PARAMS)
    
    (map-set routes { route-id: route-id }
      {
        driver: tx-sender,
        start-point: start,
        end-point: end,
        distance: distance,
        estimated-time: estimated-time,
        actual-time: u0,
        efficiency-score: u0,
        reward-amount: u0,
        completed: false,
        claimed: false,
        timestamp: block-height
      }
    )
    (ok route-id)
  )
)

(define-public (complete-route (route-id uint) (actual-time uint))
  (let (
    (route-data (unwrap! (map-get? routes { route-id: route-id }) ERR_NOT_FOUND))
  )
    (asserts! (is-eq (get driver route-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get completed route-data)) ERR_ALREADY_EXISTS)
    (asserts! (> actual-time u0) ERR_INVALID_PARAMS)
    
    (let (
      (efficiency (if (<= actual-time (get estimated-time route-data))
                    u100
                    (/ (* (get estimated-time route-data) u100) actual-time)))
      (reward (if (>= efficiency (var-get min-efficiency-score))
                (calculate-reward efficiency (get distance route-data))
                u0))
    )
      (map-set routes { route-id: route-id }
        (merge route-data {
          actual-time: actual-time,
          efficiency-score: efficiency,
          reward-amount: reward,
          completed: true
        })
      )
      (var-set total-routes-optimized (+ (var-get total-routes-optimized) u1))
      (ok { efficiency: efficiency, reward: reward })
    )
  )
)

(define-public (claim-reward (route-id uint))
  (let (
    (route-data (unwrap! (map-get? routes { route-id: route-id }) ERR_NOT_FOUND))
  )
    (asserts! (is-eq (get driver route-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get completed route-data) ERR_ROUTE_NOT_COMPLETED)
    (asserts! (not (get claimed route-data)) ERR_ALREADY_CLAIMED)
    (asserts! (>= (get reward-amount route-data) u1) ERR_INVALID_PARAMS)
    (asserts! (>= (var-get reward-pool) (get reward-amount route-data)) ERR_INSUFFICIENT_BALANCE)
    
    (var-set reward-pool (- (var-get reward-pool) (get reward-amount route-data)))
    (map-set routes { route-id: route-id } (merge route-data { claimed: true }))
    (update-user-stats tx-sender (get efficiency-score route-data) (get reward-amount route-data))
    
    (ok (get reward-amount route-data))
  )
)

;; Admin Functions
(define-public (add-funds (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_PARAMS)
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok (var-get reward-pool))
  )
)

(define-public (set-min-efficiency (new-min uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (and (>= new-min u0) (<= new-min u100)) ERR_INVALID_PARAMS)
    (var-set min-efficiency-score new-min)
    (ok new-min)
  )
)

(define-public (set-base-reward (new-reward uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-reward u0) ERR_INVALID_PARAMS)
    (var-set base-reward new-reward)
    (ok new-reward)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set route-verifiers { verifier: verifier } { active: true, verified-count: u0 })
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-route (route-id uint))
  (map-get? routes { route-id: route-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-reward-pool)
  (ok (var-get reward-pool))
)

(define-read-only (get-contract-stats)
  (ok {
    reward-pool: (var-get reward-pool),
    total-routes: (var-get total-routes-optimized),
    min-efficiency: (var-get min-efficiency-score),
    base-reward: (var-get base-reward),
    paused: (var-get contract-paused)
  })
)

(define-read-only (get-user-reputation (user principal))
  (ok (get reputation-score (default-to 
    { total-routes: u0, total-rewards: u0, avg-efficiency: u0, reputation-score: u0 }
    (map-get? user-stats { user: user })
  )))
)

(define-read-only (is-verifier (verifier principal))
  (default-to false (get active (map-get? route-verifiers { verifier: verifier })))
)