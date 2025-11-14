;; Government Expenditure Tracker Smart Contract
;; Provides transparent, immutable tracking of public spending

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_DEPARTMENT (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_BUDGET_EXCEEDED (err u103))
(define-constant ERR_EXPENDITURE_NOT_FOUND (err u104))
(define-constant ERR_DEPARTMENT_EXISTS (err u105))
(define-constant ERR_DEPARTMENT_NOT_FOUND (err u106))
(define-constant ERR_INVALID_PERIOD (err u107))
(define-constant ERR_CONTRACT_LOCKED (err u108))
(define-constant ERR_INVALID_OFFICIAL (err u109))
(define-constant ERR_ALREADY_APPROVED (err u110))

;; Data Variables
(define-data-var expenditure-nonce uint u0)
(define-data-var department-nonce uint u0)
(define-data-var contract-locked bool false)
(define-data-var current-fiscal-period uint u1)

;; Data Maps

;; Department information storage
(define-map departments
    { department-id: uint }
    {
        name: (string-ascii 100),
        total-budget: uint,
        spent-amount: uint,
        official: principal,
        active: bool,
        created-at: uint
    }
)

;; Expenditure records with full details
(define-map expenditures
    { expenditure-id: uint }
    {
        department-id: uint,
        amount: uint,
        vendor: (string-ascii 100),
        purpose: (string-ascii 200),
        category: (string-ascii 50),
        fiscal-period: uint,
        recorded-by: principal,
        approved: bool,
        block-height: uint,
        timestamp: uint
    }
)

;; Department name to ID mapping for quick lookups
(define-map department-name-registry
    { name: (string-ascii 100) }
    { department-id: uint }
)

;; Authorized officials who can record expenditures
(define-map authorized-officials
    { official: principal }
    { authorized: bool, department-id: uint }
)

;; Fiscal period budget tracking
(define-map period-budgets
    { department-id: uint, fiscal-period: uint }
    { allocated: uint, spent: uint }
)

;; Administrator registry
(define-map administrators
    { admin: principal }
    { authorized: bool }
)

;; Expenditure approval requirements
(define-map approval-thresholds
    { department-id: uint }
    { threshold-amount: uint }
)

;; Initialize contract owner as first admin
(map-set administrators { admin: CONTRACT_OWNER } { authorized: true })

;; Read-Only Functions

;; Get department details by ID
(define-read-only (get-department (department-id uint))
    (map-get? departments { department-id: department-id })
)

;; Get expenditure details by ID
(define-read-only (get-expenditure (expenditure-id uint))
    (map-get? expenditures { expenditure-id: expenditure-id })
)

;; Get department ID by name
(define-read-only (get-department-by-name (name (string-ascii 100)))
    (map-get? department-name-registry { name: name })
)

;; Check if principal is authorized official
(define-read-only (is-authorized-official (official principal))
    (default-to false 
        (get authorized (map-get? authorized-officials { official: official }))
    )
)

;; Check if principal is administrator
(define-read-only (is-administrator (admin principal))
    (default-to false 
        (get authorized (map-get? administrators { admin: admin }))
    )
)

;; Get department spending for specific fiscal period
(define-read-only (get-period-spending (department-id uint) (fiscal-period uint))
    (map-get? period-budgets { department-id: department-id, fiscal-period: fiscal-period })
)

;; Calculate remaining budget for department
(define-read-only (get-remaining-budget (department-id uint))
    (match (map-get? departments { department-id: department-id })
        dept (ok (- (get total-budget dept) (get spent-amount dept)))
        ERR_DEPARTMENT_NOT_FOUND
    )
)

;; Get current fiscal period
(define-read-only (get-current-period)
    (ok (var-get current-fiscal-period))
)

;; Get total expenditures count
(define-read-only (get-total-expenditures)
    (ok (var-get expenditure-nonce))
)

;; Get total departments count
(define-read-only (get-total-departments)
    (ok (var-get department-nonce))
)

;; Check if contract is locked
(define-read-only (is-contract-locked)
    (ok (var-get contract-locked))
)

;; Public Functions

;; Register a new government department
(define-public (register-department 
    (name (string-ascii 100))
    (budget uint)
    (official principal)
)
    (let
        (
            (new-dept-id (+ (var-get department-nonce) u1))
        )
        (asserts! (is-administrator tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? department-name-registry { name: name })) ERR_DEPARTMENT_EXISTS)
        (asserts! (> budget u0) ERR_INVALID_AMOUNT)
        
        (map-set departments
            { department-id: new-dept-id }
            {
                name: name,
                total-budget: budget,
                spent-amount: u0,
                official: official,
                active: true,
                created-at: stacks-block-height
            }
        )
        
        (map-set department-name-registry { name: name } { department-id: new-dept-id })
        (map-set authorized-officials { official: official } { authorized: true, department-id: new-dept-id })
        (map-set approval-thresholds { department-id: new-dept-id } { threshold-amount: u100000 })
        
        (var-set department-nonce new-dept-id)
        (ok new-dept-id)
    )
)

;; Record a new expenditure
(define-public (record-expenditure
    (department-id uint)
    (amount uint)
    (vendor (string-ascii 100))
    (purpose (string-ascii 200))
    (category (string-ascii 50))
)
    (let
        (
            (new-exp-id (+ (var-get expenditure-nonce) u1))
            (dept (unwrap! (map-get? departments { department-id: department-id }) ERR_DEPARTMENT_NOT_FOUND))
            (current-period (var-get current-fiscal-period))
            (period-data (default-to 
                { allocated: (get total-budget dept), spent: u0 }
                (map-get? period-budgets { department-id: department-id, fiscal-period: current-period })
            ))
        )
        (asserts! (not (var-get contract-locked)) ERR_CONTRACT_LOCKED)
        (asserts! (is-authorized-official tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (get active dept) ERR_INVALID_DEPARTMENT)
        (asserts! (<= (+ (get spent-amount dept) amount) (get total-budget dept)) ERR_BUDGET_EXCEEDED)
        
        (map-set expenditures
            { expenditure-id: new-exp-id }
            {
                department-id: department-id,
                amount: amount,
                vendor: vendor,
                purpose: purpose,
                category: category,
                fiscal-period: current-period,
                recorded-by: tx-sender,
                approved: false,
                block-height: stacks-block-height,
                timestamp: stacks-block-height
            }
        )
        
        (map-set departments
            { department-id: department-id }
            (merge dept { spent-amount: (+ (get spent-amount dept) amount) })
        )
        
        (map-set period-budgets
            { department-id: department-id, fiscal-period: current-period }
            { 
                allocated: (get allocated period-data),
                spent: (+ (get spent period-data) amount)
            }
        )
        
        (var-set expenditure-nonce new-exp-id)
        (ok new-exp-id)
    )
)

;; Approve expenditure (for high-value transactions)
(define-public (approve-expenditure (expenditure-id uint))
    (let
        (
            (exp (unwrap! (map-get? expenditures { expenditure-id: expenditure-id }) ERR_EXPENDITURE_NOT_FOUND))
        )
        (asserts! (is-administrator tx-sender) ERR_UNAUTHORIZED)
        (asserts! (not (get approved exp)) ERR_ALREADY_APPROVED)
        
        (map-set expenditures
            { expenditure-id: expenditure-id }
            (merge exp { approved: true })
        )
        (ok true)
    )
)

;; Update department budget
(define-public (update-department-budget (department-id uint) (new-budget uint))
    (let
        (
            (dept (unwrap! (map-get? departments { department-id: department-id }) ERR_DEPARTMENT_NOT_FOUND))
        )
        (asserts! (is-administrator tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> new-budget u0) ERR_INVALID_AMOUNT)
        
        (map-set departments
            { department-id: department-id }
            (merge dept { total-budget: new-budget })
        )
        (ok true)
    )
)

;; Add new administrator
(define-public (add-administrator (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set administrators { admin: new-admin } { authorized: true })
        (ok true)
    )
)

;; Authorize new official for a department
(define-public (authorize-official (official principal) (department-id uint))
    (begin
        (asserts! (is-administrator tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? departments { department-id: department-id })) ERR_DEPARTMENT_NOT_FOUND)
        
        (map-set authorized-officials 
            { official: official } 
            { authorized: true, department-id: department-id }
        )
        (ok true)
    )
)

;; Deactivate department
(define-public (deactivate-department (department-id uint))
    (let
        (
            (dept (unwrap! (map-get? departments { department-id: department-id }) ERR_DEPARTMENT_NOT_FOUND))
        )
        (asserts! (is-administrator tx-sender) ERR_UNAUTHORIZED)
        
        (map-set departments
            { department-id: department-id }
            (merge dept { active: false })
        )
        (ok true)
    )
)

;; Advance to next fiscal period
(define-public (advance-fiscal-period)
    (begin
        (asserts! (is-administrator tx-sender) ERR_UNAUTHORIZED)
        (var-set current-fiscal-period (+ (var-get current-fiscal-period) u1))
        (ok (var-get current-fiscal-period))
    )
)

;; Lock contract (emergency function)
(define-public (lock-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-locked true)
        (ok true)
    )
)

;; Unlock contract
(define-public (unlock-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-locked false)
        (ok true)
    )
)

;; Set approval threshold for department
(define-public (set-approval-threshold (department-id uint) (threshold uint))
    (begin
        (asserts! (is-administrator tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? departments { department-id: department-id })) ERR_DEPARTMENT_NOT_FOUND)
        
        (map-set approval-thresholds
            { department-id: department-id }
            { threshold-amount: threshold }
        )
        (ok true)
    )
)

