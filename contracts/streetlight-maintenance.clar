;; Streetlight Maintenance System
;; A blockchain-based platform for managing streetlight repair requests and completion verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-not-claimed (err u106))
(define-constant err-invalid-priority (err u107))
(define-constant err-invalid-location (err u108))
(define-constant err-worker-not-registered (err u109))
(define-constant err-already-completed (err u110))
(define-constant err-not-worker (err u111))
(define-constant err-invalid-verification (err u112))
(define-constant err-request-not-open (err u113))

;; Request status codes
(define-constant status-open u1)
(define-constant status-claimed u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-verified u5)
(define-constant status-cancelled u6)

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-emergency u4)

;; Data Variables
(define-data-var request-counter uint u0)
(define-data-var worker-counter uint u0)
(define-data-var completion-counter uint u0)
(define-data-var total-requests uint u0)
(define-data-var total-completions uint u0)
(define-data-var total-verified uint u0)

;; Data Maps

;; Repair request details
(define-map repair-requests
  { request-id: uint }
  {
    reporter: principal,
    location-lat: int,
    location-long: int,
    street-address: (string-ascii 200),
    issue-description: (string-ascii 500),
    priority: uint,
    status: uint,
    reported-at: uint,
    claimed-by: (optional principal),
    claimed-at: (optional uint),
    completed-at: (optional uint),
    verified-at: (optional uint),
    estimated-cost: uint
  }
)

;; Worker registration and stats
(define-map registered-workers
  { worker: principal }
  {
    worker-id: uint,
    registered-at: uint,
    total-claimed: uint,
    total-completed: uint,
    total-verified: uint,
    is-active: bool,
    specialization: (string-ascii 100)
  }
)

;; Completion reports
(define-map completion-reports
  { report-id: uint }
  {
    request-id: uint,
    worker: principal,
    completion-notes: (string-ascii 500),
    materials-used: (string-ascii 300),
    actual-cost: uint,
    work-duration-hours: uint,
    completed-at: uint,
    verified: bool,
    verified-by: (optional principal),
    verification-notes: (optional (string-ascii 300))
  }
)

;; Map request to completion report
(define-map request-to-report
  { request-id: uint }
  { report-id: uint }
)

;; Worker active claims (prevents claiming multiple at once)
(define-map worker-active-claims
  { worker: principal }
  { request-id: uint, claimed-at: uint }
)

;; Supervisor privileges
(define-map supervisors
  { supervisor: principal }
  { is-supervisor: bool, assigned-at: uint }
)

;; Request priority queue tracking
(define-map priority-counts
  { priority: uint }
  { count: uint }
)

;; Location-based request tracking
(define-map location-requests
  { street-address: (string-ascii 200) }
  { request-ids: (list 50 uint) }
)

;; Read-only functions

(define-read-only (get-request (request-id uint))
  (map-get? repair-requests { request-id: request-id })
)

(define-read-only (get-worker-info (worker principal))
  (map-get? registered-workers { worker: worker })
)

(define-read-only (get-completion-report (report-id uint))
  (map-get? completion-reports { report-id: report-id })
)

(define-read-only (get-report-by-request (request-id uint))
  (match (map-get? request-to-report { request-id: request-id })
    report-data (map-get? completion-reports { report-id: (get report-id report-data) })
    none
  )
)

(define-read-only (is-worker-registered (worker principal))
  (match (map-get? registered-workers { worker: worker })
    worker-data (get is-active worker-data)
    false
  )
)

(define-read-only (is-supervisor (user principal))
  (match (map-get? supervisors { supervisor: user })
    supervisor-data (get is-supervisor supervisor-data)
    false
  )
)

(define-read-only (get-worker-active-claim (worker principal))
  (map-get? worker-active-claims { worker: worker })
)

(define-read-only (get-total-requests)
  (var-get total-requests)
)

(define-read-only (get-total-completions)
  (var-get total-completions)
)

(define-read-only (get-total-verified)
  (var-get total-verified)
)

(define-read-only (get-priority-count (priority uint))
  (default-to { count: u0 } (map-get? priority-counts { priority: priority }))
)

(define-read-only (get-request-counter)
  (var-get request-counter)
)

;; Public functions

;; Register as a maintenance worker
(define-public (register-worker (specialization (string-ascii 100)))
  (let
    (
      (worker tx-sender)
      (new-worker-id (+ (var-get worker-counter) u1))
    )
    (asserts! (is-none (map-get? registered-workers { worker: worker })) err-already-exists)
    (map-set registered-workers
      { worker: worker }
      {
        worker-id: new-worker-id,
        registered-at: stacks-block-height,
        total-claimed: u0,
        total-completed: u0,
        total-verified: u0,
        is-active: true,
        specialization: specialization
      }
    )
    (var-set worker-counter new-worker-id)
    (ok new-worker-id)
  )
)

;; Submit a repair request
(define-public (submit-repair-request
  (location-lat int)
  (location-long int)
  (street-address (string-ascii 200))
  (issue-description (string-ascii 500))
  (priority uint)
  (estimated-cost uint))
  (let
    (
      (new-request-id (+ (var-get request-counter) u1))
      (reporter tx-sender)
    )
    (asserts! (and (>= priority priority-low) (<= priority priority-emergency)) err-invalid-priority)
    (asserts! (> (len street-address) u0) err-invalid-location)
    
    (map-set repair-requests
      { request-id: new-request-id }
      {
        reporter: reporter,
        location-lat: location-lat,
        location-long: location-long,
        street-address: street-address,
        issue-description: issue-description,
        priority: priority,
        status: status-open,
        reported-at: stacks-block-height,
        claimed-by: none,
        claimed-at: none,
        completed-at: none,
        verified-at: none,
        estimated-cost: estimated-cost
      }
    )
    
    ;; Update counters
    (var-set request-counter new-request-id)
    (var-set total-requests (+ (var-get total-requests) u1))
    
    ;; Update priority count
    (let
      (
        (current-priority-count (get count (get-priority-count priority)))
      )
      (map-set priority-counts
        { priority: priority }
        { count: (+ current-priority-count u1) }
      )
    )
    
    (ok new-request-id)
  )
)

;; Claim a repair request
(define-public (claim-repair-request (request-id uint))
  (let
    (
      (worker tx-sender)
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
      (worker-info (unwrap! (map-get? registered-workers { worker: worker }) err-worker-not-registered))
    )
    (asserts! (get is-active worker-info) err-unauthorized)
    (asserts! (is-eq (get status request) status-open) err-request-not-open)
    (asserts! (is-none (get claimed-by request)) err-already-claimed)
    (asserts! (is-none (map-get? worker-active-claims { worker: worker })) err-already-claimed)
    
    ;; Update request with claim
    (map-set repair-requests
      { request-id: request-id }
      (merge request {
        claimed-by: (some worker),
        claimed-at: (some stacks-block-height),
        status: status-claimed
      })
    )
    
    ;; Record active claim
    (map-set worker-active-claims
      { worker: worker }
      { request-id: request-id, claimed-at: stacks-block-height }
    )
    
    ;; Update worker stats
    (map-set registered-workers
      { worker: worker }
      (merge worker-info {
        total-claimed: (+ (get total-claimed worker-info) u1)
      })
    )
    
    (ok true)
  )
)

;; Update request status to in-progress
(define-public (start-repair (request-id uint))
  (let
    (
      (worker tx-sender)
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-eq (some worker) (get claimed-by request)) err-not-worker)
    (asserts! (is-eq (get status request) status-claimed) err-invalid-status)
    
    (map-set repair-requests
      { request-id: request-id }
      (merge request { status: status-in-progress })
    )
    
    (ok true)
  )
)

;; Submit completion report
(define-public (submit-completion-report
  (request-id uint)
  (completion-notes (string-ascii 500))
  (materials-used (string-ascii 300))
  (actual-cost uint)
  (work-duration-hours uint))
  (let
    (
      (worker tx-sender)
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
      (worker-info (unwrap! (map-get? registered-workers { worker: worker }) err-worker-not-registered))
      (new-report-id (+ (var-get completion-counter) u1))
    )
    (asserts! (is-eq (some worker) (get claimed-by request)) err-not-worker)
    (asserts! (or (is-eq (get status request) status-claimed) (is-eq (get status request) status-in-progress)) err-invalid-status)
    (asserts! (is-none (map-get? request-to-report { request-id: request-id })) err-already-completed)
    
    ;; Create completion report
    (map-set completion-reports
      { report-id: new-report-id }
      {
        request-id: request-id,
        worker: worker,
        completion-notes: completion-notes,
        materials-used: materials-used,
        actual-cost: actual-cost,
        work-duration-hours: work-duration-hours,
        completed-at: stacks-block-height,
        verified: false,
        verified-by: none,
        verification-notes: none
      }
    )
    
    ;; Link request to report
    (map-set request-to-report
      { request-id: request-id }
      { report-id: new-report-id }
    )
    
    ;; Update request status
    (map-set repair-requests
      { request-id: request-id }
      (merge request {
        status: status-completed,
        completed-at: (some stacks-block-height)
      })
    )
    
    ;; Clear active claim
    (map-delete worker-active-claims { worker: worker })
    
    ;; Update worker stats
    (map-set registered-workers
      { worker: worker }
      (merge worker-info {
        total-completed: (+ (get total-completed worker-info) u1)
      })
    )
    
    ;; Update global counter
    (var-set completion-counter new-report-id)
    (var-set total-completions (+ (var-get total-completions) u1))
    
    (ok new-report-id)
  )
)

;; Verify completion (by supervisor or original reporter)
(define-public (verify-completion
  (report-id uint)
  (verification-notes (string-ascii 300)))
  (let
    (
      (verifier tx-sender)
      (report (unwrap! (map-get? completion-reports { report-id: report-id }) err-not-found))
      (request (unwrap! (map-get? repair-requests { request-id: (get request-id report) }) err-not-found))
      (worker (get worker report))
      (worker-info (unwrap! (map-get? registered-workers { worker: worker }) err-worker-not-registered))
    )
    (asserts! (not (get verified report)) err-already-completed)
    (asserts! (or
      (is-supervisor verifier)
      (is-eq verifier (get reporter request))
    ) err-unauthorized)
    (asserts! (is-eq (get status request) status-completed) err-invalid-status)
    
    ;; Update report with verification
    (map-set completion-reports
      { report-id: report-id }
      (merge report {
        verified: true,
        verified-by: (some verifier),
        verification-notes: (some verification-notes)
      })
    )
    
    ;; Update request status
    (map-set repair-requests
      { request-id: (get request-id report) }
      (merge request {
        status: status-verified,
        verified-at: (some stacks-block-height)
      })
    )
    
    ;; Update worker verified count
    (map-set registered-workers
      { worker: worker }
      (merge worker-info {
        total-verified: (+ (get total-verified worker-info) u1)
      })
    )
    
    ;; Update global counter
    (var-set total-verified (+ (var-get total-verified) u1))
    
    (ok true)
  )
)

;; Cancel a request (only reporter or supervisor)
(define-public (cancel-request (request-id uint) (reason (string-ascii 200)))
  (let
    (
      (canceller tx-sender)
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (or
      (is-eq canceller (get reporter request))
      (is-supervisor canceller)
    ) err-unauthorized)
    (asserts! (not (is-eq (get status request) status-completed)) err-already-completed)
    (asserts! (not (is-eq (get status request) status-verified)) err-already-completed)
    
    ;; If claimed, clear worker's active claim
    (match (get claimed-by request)
      claimed-worker (map-delete worker-active-claims { worker: claimed-worker })
      true
    )
    
    ;; Update request status
    (map-set repair-requests
      { request-id: request-id }
      (merge request { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Admin: Add supervisor
(define-public (add-supervisor (new-supervisor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set supervisors
      { supervisor: new-supervisor }
      { is-supervisor: true, assigned-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Admin: Remove supervisor
(define-public (remove-supervisor (supervisor-to-remove principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete supervisors { supervisor: supervisor-to-remove })
    (ok true)
  )
)

;; Admin: Deactivate worker
(define-public (deactivate-worker (worker principal))
  (let
    (
      (worker-info (unwrap! (map-get? registered-workers { worker: worker }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-supervisor tx-sender)) err-unauthorized)
    (map-set registered-workers
      { worker: worker }
      (merge worker-info { is-active: false })
    )
    (ok true)
  )
)

;; Admin: Reactivate worker
(define-public (reactivate-worker (worker principal))
  (let
    (
      (worker-info (unwrap! (map-get? registered-workers { worker: worker }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-supervisor tx-sender)) err-unauthorized)
    (map-set registered-workers
      { worker: worker }
      (merge worker-info { is-active: true })
    )
    (ok true)
  )
)

;; title: streetlight-maintenance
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

