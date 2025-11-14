;; LeaseSun - Renewable Energy Panel Tokenization Platform
;; This contract enables tokenization of solar panel ownership through fractional shares
;; and automated revenue distribution to shareholders

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant SHARES_PER_PANEL u10000)
(define-constant MIN_SHARE_PURCHASE u10)
(define-constant MAX_SHARE_PURCHASE u1000)
(define-constant REVENUE_PRECISION u1000000)

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PANEL_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_SHARES (err u102))
(define-constant ERR_INVALID_SHARE_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_PANEL_NOT_ACTIVE (err u105))
(define-constant ERR_PANEL_ALREADY_EXISTS (err u106))
(define-constant ERR_NO_REVENUE_TO_CLAIM (err u107))
(define-constant ERR_INVALID_STATUS (err u108))
(define-constant ERR_SELF_TRANSFER (err u109))
(define-constant ERR_INVALID_CAPACITY (err u110))

;; Data Variables
(define-data-var panel-counter uint u0)
(define-data-var total-panels-registered uint u0)
(define-data-var total-shares-traded uint u0)
(define-data-var total-revenue-distributed uint u0)

;; Panel status types
(define-constant STATUS_ACTIVE "active")
(define-constant STATUS_MAINTENANCE "maintenance")
(define-constant STATUS_DECOMMISSIONED "decommissioned")

;; Data Maps

;; Main panel registry storing all panel information
(define-map panels
  { panel-id: uint }
  {
    owner: principal,
    capacity-watts: uint,
    location: (string-ascii 100),
    installation-date: uint,
    expected-lifetime-years: uint,
    total-shares: uint,
    available-shares: uint,
    status: (string-ascii 20),
    registration-block: uint
  }
)

;; Track share ownership for each panel and address
(define-map share-ownership
  { panel-id: uint, owner: principal }
  { shares: uint }
)

;; Track claimable revenue for each shareholder per panel
(define-map revenue-claims
  { panel-id: uint, shareholder: principal }
  { claimable-amount: uint, total-claimed: uint }
)

;; Panel revenue and performance metrics
(define-map panel-metrics
  { panel-id: uint }
  {
    total-revenue-deposited: uint,
    total-revenue-claimed: uint,
    last-revenue-deposit: uint,
    revenue-per-share: uint
  }
)

;; Track all shareholders for a panel for revenue distribution
(define-map panel-shareholders
  { panel-id: uint, shareholder: principal }
  { is-shareholder: bool }
)

;; Read-only functions

;; Get panel details
(define-read-only (get-panel-info (panel-id uint))
  (map-get? panels { panel-id: panel-id })
)

;; Get share ownership for an address
(define-read-only (get-share-balance (panel-id uint) (owner principal))
  (default-to 
    { shares: u0 }
    (map-get? share-ownership { panel-id: panel-id, owner: owner })
  )
)

;; Get claimable revenue for a shareholder
(define-read-only (get-claimable-revenue (panel-id uint) (shareholder principal))
  (default-to
    { claimable-amount: u0, total-claimed: u0 }
    (map-get? revenue-claims { panel-id: panel-id, shareholder: shareholder })
  )
)

;; Get panel metrics
(define-read-only (get-panel-metrics (panel-id uint))
  (map-get? panel-metrics { panel-id: panel-id })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-panels: (var-get total-panels-registered),
    total-shares-traded: (var-get total-shares-traded),
    total-revenue-distributed: (var-get total-revenue-distributed)
  }
)

;; Check if address is a shareholder for a panel
(define-read-only (is-shareholder (panel-id uint) (address principal))
  (default-to
    false
    (get is-shareholder (map-get? panel-shareholders { panel-id: panel-id, shareholder: address }))
  )
)

;; Calculate share percentage (returns basis points for precision)
(define-read-only (calculate-share-percentage (panel-id uint) (owner principal))
  (let
    (
      (share-data (get-share-balance panel-id owner))
      (shares-owned (get shares share-data))
    )
    (if (> shares-owned u0)
      (some (/ (* shares-owned u10000) SHARES_PER_PANEL))
      none
    )
  )
)

;; Public functions

;; Register a new solar panel
(define-public (register-panel 
  (capacity-watts uint)
  (location (string-ascii 100))
  (installation-date uint)
  (expected-lifetime-years uint)
)
  (let
    (
      (new-panel-id (+ (var-get panel-counter) u1))
    )
    ;; Validate capacity
    (asserts! (> capacity-watts u0) ERR_INVALID_CAPACITY)
    
    ;; Check panel doesn't already exist
    (asserts! (is-none (map-get? panels { panel-id: new-panel-id })) ERR_PANEL_ALREADY_EXISTS)
    
    ;; Create panel entry
    (map-set panels
      { panel-id: new-panel-id }
      {
        owner: tx-sender,
        capacity-watts: capacity-watts,
        location: location,
        installation-date: installation-date,
        expected-lifetime-years: expected-lifetime-years,
        total-shares: SHARES_PER_PANEL,
        available-shares: SHARES_PER_PANEL,
        status: STATUS_ACTIVE,
        registration-block: stacks-block-height
      }
    )
    
    ;; Initialize panel metrics
    (map-set panel-metrics
      { panel-id: new-panel-id }
      {
        total-revenue-deposited: u0,
        total-revenue-claimed: u0,
        last-revenue-deposit: u0,
        revenue-per-share: u0
      }
    )
    
    ;; Update counters
    (var-set panel-counter new-panel-id)
    (var-set total-panels-registered (+ (var-get total-panels-registered) u1))
    
    (ok new-panel-id)
  )
)

;; Purchase shares in a solar panel
(define-public (purchase-shares (panel-id uint) (share-amount uint))
  (let
    (
      (panel (unwrap! (map-get? panels { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
      (current-shares (get shares (get-share-balance panel-id tx-sender)))
    )
    ;; Validate share amount
    (asserts! (and (>= share-amount MIN_SHARE_PURCHASE) (<= share-amount MAX_SHARE_PURCHASE)) ERR_INVALID_SHARE_AMOUNT)
    
    ;; Check panel is active
    (asserts! (is-eq (get status panel) STATUS_ACTIVE) ERR_PANEL_NOT_ACTIVE)
    
    ;; Check sufficient shares available
    (asserts! (>= (get available-shares panel) share-amount) ERR_INSUFFICIENT_SHARES)
    
    ;; Update share ownership
    (map-set share-ownership
      { panel-id: panel-id, owner: tx-sender }
      { shares: (+ current-shares share-amount) }
    )
    
    ;; Mark as shareholder
    (map-set panel-shareholders
      { panel-id: panel-id, shareholder: tx-sender }
      { is-shareholder: true }
    )
    
    ;; Update panel available shares
    (map-set panels
      { panel-id: panel-id }
      (merge panel { available-shares: (- (get available-shares panel) share-amount) })
    )
    
    ;; Update total shares traded
    (var-set total-shares-traded (+ (var-get total-shares-traded) share-amount))
    
    (ok true)
  )
)

;; Transfer shares between addresses
(define-public (transfer-shares (panel-id uint) (amount uint) (recipient principal))
  (let
    (
      (sender-shares (get shares (get-share-balance panel-id tx-sender)))
      (recipient-shares (get shares (get-share-balance panel-id recipient)))
      (panel (unwrap! (map-get? panels { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
    )
    ;; Prevent self-transfer
    (asserts! (not (is-eq tx-sender recipient)) ERR_SELF_TRANSFER)
    
    ;; Check sufficient balance
    (asserts! (>= sender-shares amount) ERR_INSUFFICIENT_BALANCE)
    
    ;; Check panel is active
    (asserts! (is-eq (get status panel) STATUS_ACTIVE) ERR_PANEL_NOT_ACTIVE)
    
    ;; Update sender balance
    (map-set share-ownership
      { panel-id: panel-id, owner: tx-sender }
      { shares: (- sender-shares amount) }
    )
    
    ;; Update recipient balance
    (map-set share-ownership
      { panel-id: panel-id, owner: recipient }
      { shares: (+ recipient-shares amount) }
    )
    
    ;; Mark recipient as shareholder
    (map-set panel-shareholders
      { panel-id: panel-id, shareholder: recipient }
      { is-shareholder: true }
    )
    
    (ok true)
  )
)

;; Deposit revenue for a panel (only panel owner)
(define-public (deposit-revenue (panel-id uint) (amount uint))
  (let
    (
      (panel (unwrap! (map-get? panels { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
      (metrics (unwrap! (map-get? panel-metrics { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
      (shares-sold (- SHARES_PER_PANEL (get available-shares panel)))
    )
    ;; Only panel owner can deposit revenue
    (asserts! (is-eq tx-sender (get owner panel)) ERR_UNAUTHORIZED)
    
    ;; Panel must be active
    (asserts! (is-eq (get status panel) STATUS_ACTIVE) ERR_PANEL_NOT_ACTIVE)
    
    ;; Calculate revenue per share with precision
    (let
      (
        (revenue-per-share-increment (if (> shares-sold u0)
          (/ (* amount REVENUE_PRECISION) shares-sold)
          u0
        ))
      )
      ;; Update panel metrics
      (map-set panel-metrics
        { panel-id: panel-id }
        {
          total-revenue-deposited: (+ (get total-revenue-deposited metrics) amount),
          total-revenue-claimed: (get total-revenue-claimed metrics),
          last-revenue-deposit: stacks-block-height,
          revenue-per-share: (+ (get revenue-per-share metrics) revenue-per-share-increment)
        }
      )
      
      (ok true)
    )
  )
)

;; Claim accumulated revenue for a shareholder
(define-public (claim-revenue (panel-id uint))
  (let
    (
      (panel (unwrap! (map-get? panels { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
      (metrics (unwrap! (map-get? panel-metrics { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
      (share-data (get-share-balance panel-id tx-sender))
      (shares-owned (get shares share-data))
      (revenue-per-share (get revenue-per-share metrics))
    )
    ;; Must be a shareholder
    (asserts! (> shares-owned u0) ERR_UNAUTHORIZED)
    
    ;; Calculate claimable amount
    (let
      (
        (total-entitled (/ (* shares-owned revenue-per-share) REVENUE_PRECISION))
        (claim-data (get-claimable-revenue panel-id tx-sender))
        (already-claimed (get total-claimed claim-data))
        (claimable (if (> total-entitled already-claimed)
          (- total-entitled already-claimed)
          u0
        ))
      )
      ;; Must have revenue to claim
      (asserts! (> claimable u0) ERR_NO_REVENUE_TO_CLAIM)
      
      ;; Update claim record
      (map-set revenue-claims
        { panel-id: panel-id, shareholder: tx-sender }
        {
          claimable-amount: u0,
          total-claimed: (+ already-claimed claimable)
        }
      )
      
      ;; Update metrics
      (map-set panel-metrics
        { panel-id: panel-id }
        (merge metrics { 
          total-revenue-claimed: (+ (get total-revenue-claimed metrics) claimable)
        })
      )
      
      ;; Update global counter
      (var-set total-revenue-distributed (+ (var-get total-revenue-distributed) claimable))
      
      (ok claimable)
    )
  )
)

;; Update panel status (only panel owner)
(define-public (update-panel-status (panel-id uint) (new-status (string-ascii 20)))
  (let
    (
      (panel (unwrap! (map-get? panels { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
    )
    ;; Only panel owner can update status
    (asserts! (is-eq tx-sender (get owner panel)) ERR_UNAUTHORIZED)
    
    ;; Validate status
    (asserts! 
      (or 
        (is-eq new-status STATUS_ACTIVE)
        (or (is-eq new-status STATUS_MAINTENANCE) (is-eq new-status STATUS_DECOMMISSIONED))
      )
      ERR_INVALID_STATUS
    )
    
    ;; Update panel status
    (map-set panels
      { panel-id: panel-id }
      (merge panel { status: new-status })
    )
    
    (ok true)
  )
)

;; Transfer panel ownership (only current owner)
(define-public (transfer-panel-ownership (panel-id uint) (new-owner principal))
  (let
    (
      (panel (unwrap! (map-get? panels { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
    )
    ;; Only current owner can transfer
    (asserts! (is-eq tx-sender (get owner panel)) ERR_UNAUTHORIZED)
    
    ;; Prevent self-transfer
    (asserts! (not (is-eq tx-sender new-owner)) ERR_SELF_TRANSFER)
    
    ;; Update panel owner
    (map-set panels
      { panel-id: panel-id }
      (merge panel { owner: new-owner })
    )
    
    (ok true)
  )
)

;; Decommission a panel (only owner, irreversible)
(define-public (decommission-panel (panel-id uint))
  (let
    (
      (panel (unwrap! (map-get? panels { panel-id: panel-id }) ERR_PANEL_NOT_FOUND))
    )
    ;; Only panel owner can decommission
    (asserts! (is-eq tx-sender (get owner panel)) ERR_UNAUTHORIZED)
    
    ;; Update status to decommissioned
    (map-set panels
      { panel-id: panel-id }
      (merge panel { 
        status: STATUS_DECOMMISSIONED,
        available-shares: u0
      })
    )
    
    (ok true)
  )
)

;; title: lease-sun-core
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

