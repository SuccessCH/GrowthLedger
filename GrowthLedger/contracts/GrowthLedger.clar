;; GrowthLedger - Progressive Asset Accumulation System
;; A smart contract for structured wealth building through milestone-based savings

;; Constants
(define-constant contract-admin tx-sender)
(define-constant err-admin-only (err u100))
(define-constant err-account-not-found (err u101))
(define-constant err-account-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-account-locked (err u105))
(define-constant err-unauthorized-action (err u106))

;; Data Variables
(define-data-var total-accounts-created uint u0)
(define-data-var withdrawal-fee uint u100) ;; 1% = 100 basis points

;; Data Maps
(define-map growth-accounts
  { holder: principal }
  {
    account-name: (string-ascii 50),
    milestone-target: uint,
    accumulated-balance: uint,
    deposit-amount: uint,
    deposit-frequency-blocks: uint, ;; blocks between scheduled deposits
    last-deposit-block: uint,
    account-created-block: uint,
    account-active: bool,
    compound-interest-enabled: bool
  }
)

(define-map holder-statistics
  { holder: principal }
  { 
    total-deposited: uint,
    total-withdrawn: uint,
    reward-credits: uint
  }
)

(define-map activity-log
  { holder: principal, log-id: uint }
  {
    log-amount: uint,
    block-recorded: uint,
    activity-type: (string-ascii 20) ;; "deposit", "milestone-reached", "reward"
  }
)

(define-map holder-log-count
  { holder: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-account-details (holder principal))
  (map-get? growth-accounts { holder: holder })
)

(define-read-only (get-holder-statistics (holder principal))
  (default-to 
    { total-deposited: u0, total-withdrawn: u0, reward-credits: u0 }
    (map-get? holder-statistics { holder: holder })
  )
)

(define-read-only (get-activity-record (holder principal) (log-id uint))
  (map-get? activity-log { holder: holder, log-id: log-id })
)

(define-read-only (get-withdrawal-fee)
  (var-get withdrawal-fee)
)

(define-read-only (calculate-milestone-progress (holder principal))
  (let (
    (account (unwrap! (get-account-details holder) (err err-account-not-found)))
  )
    (ok {
      progress-percentage: (/ (* (get accumulated-balance account) u10000) (get milestone-target account)),
      remaining-amount: (- (get milestone-target account) (get accumulated-balance account))
    })
  )
)

(define-read-only (get-activity-count (holder principal))
  (default-to 
    { count: u0 }
    (map-get? holder-log-count { holder: holder })
  )
)

(define-read-only (get-current-block)
  stacks-block-height
)

;; Public functions
(define-public (create-account 
  (account-name (string-ascii 50))
  (milestone-target uint)
  (deposit-amount uint)
  (deposit-frequency-blocks uint)
  (compound-interest-enabled bool)
)
  (let (
    (existing-account (get-account-details tx-sender))
    (creation-block stacks-block-height)
  )
    (asserts! (is-none existing-account) err-account-exists)
    (asserts! (> milestone-target u0) err-invalid-input)
    
    (map-set growth-accounts
      { holder: tx-sender }
      {
        account-name: account-name,
        milestone-target: milestone-target,
        accumulated-balance: u0,
        deposit-amount: deposit-amount,
        deposit-frequency-blocks: deposit-frequency-blocks,
        last-deposit-block: creation-block,
        account-created-block: creation-block,
        account-active: true,
        compound-interest-enabled: compound-interest-enabled
      }
    )
    
    (var-set total-accounts-created (+ (var-get total-accounts-created) u1))
    (ok true)
  )
)

(define-public (deposit-funds (contribution-amount uint))
  (let (
    (account (unwrap! (get-account-details tx-sender) err-account-not-found))
    (stats (get-holder-statistics tx-sender))
    (log-id (get count (get-activity-count tx-sender)))
    (current-block stacks-block-height)
  )
    (asserts! (> contribution-amount u0) err-invalid-input)
    (asserts! (get account-active account) err-account-locked)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
    
    ;; Update account balance
    (map-set growth-accounts
      { holder: tx-sender }
      (merge account {
        accumulated-balance: (+ (get accumulated-balance account) contribution-amount),
        last-deposit-block: current-block
      })
    )
    
    ;; Update holder statistics
    (map-set holder-statistics
      { holder: tx-sender }
      (merge stats {
        total-deposited: (+ (get total-deposited stats) contribution-amount)
      })
    )
    
    ;; Record activity log entry
    (map-set activity-log
      { holder: tx-sender, log-id: log-id }
      {
        log-amount: contribution-amount,
        block-recorded: current-block,
        activity-type: "deposit"
      }
    )
    
    ;; Increment log counter
    (map-set holder-log-count
      { holder: tx-sender }
      { count: (+ log-id u1) }
    )
    
    (ok true)
  )
)

(define-public (withdraw-balance (withdrawal-amount uint))
  (let (
    (account (unwrap! (get-account-details tx-sender) err-account-not-found))
    (stats (get-holder-statistics tx-sender))
    (fee-amount (/ (* withdrawal-amount (var-get withdrawal-fee)) u10000))
    (net-amount (- withdrawal-amount fee-amount))
  )
    (asserts! (> withdrawal-amount u0) err-invalid-input)
    (asserts! (>= (get accumulated-balance account) withdrawal-amount) err-insufficient-funds)
    
    ;; Transfer STX from contract to holder (minus fee)
    (try! (as-contract (stx-transfer? net-amount tx-sender tx-sender)))
    
    ;; Update account balance
    (map-set growth-accounts
      { holder: tx-sender }
      (merge account {
        accumulated-balance: (- (get accumulated-balance account) withdrawal-amount)
      })
    )
    
    ;; Update holder statistics
    (map-set holder-statistics
      { holder: tx-sender }
      (merge stats {
        total-withdrawn: (+ (get total-withdrawn stats) withdrawal-amount)
      })
    )
    
    (ok net-amount)
  )
)

(define-public (update-milestone-target (new-target uint))
  (let (
    (account (unwrap! (get-account-details tx-sender) err-account-not-found))
  )
    (asserts! (> new-target u0) err-invalid-input)
    
    (map-set growth-accounts
      { holder: tx-sender }
      (merge account { milestone-target: new-target })
    )
    (ok true)
  )
)

(define-public (toggle-account-status)
  (let (
    (account (unwrap! (get-account-details tx-sender) err-account-not-found))
  )
    (map-set growth-accounts
      { holder: tx-sender }
      (merge account { account-active: (not (get account-active account)) })
    )
    (ok (not (get account-active account)))
  )
)

(define-public (award-reward-credit (beneficiary principal) (reward-amount uint))
  (let (
    (account (unwrap! (get-account-details beneficiary) err-account-not-found))
    (stats (get-holder-statistics beneficiary))
    (log-id (get count (get-activity-count beneficiary)))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender contract-admin) err-admin-only)
    (asserts! (> reward-amount u0) err-invalid-input)
    
    ;; Update account balance
    (map-set growth-accounts
      { holder: beneficiary }
      (merge account {
        accumulated-balance: (+ (get accumulated-balance account) reward-amount)
      })
    )
    
    ;; Update holder statistics with reward credits
    (map-set holder-statistics
      { holder: beneficiary }
      (merge stats {
        reward-credits: (+ (get reward-credits stats) reward-amount)
      })
    )
    
    ;; Record as reward entry
    (map-set activity-log
      { holder: beneficiary, log-id: log-id }
      {
        log-amount: reward-amount,
        block-recorded: current-block,
        activity-type: "reward"
      }
    )
    
    (map-set holder-log-count
      { holder: beneficiary }
      { count: (+ log-id u1) }
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (adjust-withdrawal-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-admin) err-admin-only)
    (asserts! (<= new-fee u1000) err-invalid-input) ;; Max 10%
    (var-set withdrawal-fee new-fee)
    (ok true)
  )
)