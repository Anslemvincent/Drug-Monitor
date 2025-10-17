;; Pharmaceutical Drug Development Lifecycle Management System Contract
;; 
;; This smart contract manages the complete pharmaceutical drug development pipeline on the blockchain,
;; tracking drugs from initial discovery through regulatory approval and market release. It handles
;; clinical trial management, research data verification, investment tracking, and regulatory compliance.
;; The system ensures transparency, immutability, and accountability across all phases of drug development.

;; Error codes for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-DRUG-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PHASE (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-INVALID-TRANSITION (err u105))
(define-constant ERR-APPROVAL-REQUIRED (err u106))
(define-constant ERR-TRIAL-ACTIVE (err u107))
(define-constant ERR-INVALID-PARAMETERS (err u108))
(define-constant ERR-INVALID-ADDRESS (err u109))

;; Contract owner principal
(define-constant contract-owner tx-sender)

;; Development phase identifiers
(define-constant phase-discovery u0)
(define-constant phase-preclinical u1)
(define-constant phase-clinical-i u2)
(define-constant phase-clinical-ii u3)
(define-constant phase-clinical-iii u4)
(define-constant phase-regulatory-review u5)
(define-constant phase-market-approved u6)

;; Trial status codes
(define-constant status-planned u0)
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-suspended u3)
(define-constant status-terminated u4)

;; System constraints and limits
(define-constant max-patent-blocks u5256000)
(define-constant max-participants u100000)
(define-constant max-funding-microstx u1000000000000)
(define-constant min-string-length u1)

;; Core drug compound registry mapping drug IDs to their complete development data
(define-map drug-registry
  { drug-id: uint }
  {
    name: (string-ascii 100),
    lead-developer: principal,
    phase: uint,
    total-funding: uint,
    patent-expiry: uint,
    approved: bool,
    created-at: uint
  }
)

;; Clinical trial tracking system for managing all trial phases and results
(define-map trial-registry
  { trial-id: uint }
  {
    drug-id: uint,
    phase: uint,
    participants: uint,
    status: uint,
    started-at: uint,
    completed-at: (optional uint),
    results: (optional (string-ascii 500)),
    budget: uint
  }
)

;; Research data verification ledger for scientific findings and peer review
(define-map research-registry
  { data-id: uint }
  {
    drug-id: uint,
    researcher: principal,
    data-hash: (buff 32),
    submitted-at: uint,
    verified: bool
  }
)

;; Investment tracking for funding rounds and investor contributions
(define-map funding-registry
  { round-id: uint }
  {
    drug-id: uint,
    amount: uint,
    investor: principal,
    phase-at-investment: uint,
    invested-at: uint
  }
)

;; Regulatory submission tracking for approval processes
(define-map submission-registry
  { submission-id: uint }
  {
    drug-id: uint,
    category: (string-ascii 50),
    submitted-at: uint,
    approved: bool,
    reviewer: principal
  }
)

;; Auto-incrementing counters for generating unique identifiers
(define-data-var drug-counter uint u0)
(define-data-var trial-counter uint u0)
(define-data-var data-counter uint u0)
(define-data-var round-counter uint u0)
(define-data-var submission-counter uint u0)

;; Access control lists for authorized participants
(define-map researcher-access principal bool)
(define-map regulator-access principal bool)

;; Initialize contract owner with full permissions
(map-set researcher-access contract-owner true)
(map-set regulator-access contract-owner true)

;; Validates that a principal is not the zero address
(define-private (is-valid-address (address principal))
  (not (is-eq address 'SP000000000000000000002Q6VF78))
)

;; Validates that a string has minimum required length
(define-private (is-valid-name (name (string-ascii 100)))
  (> (len name) u0)
)

;; Validates regulatory submission category string
(define-private (is-valid-category (category (string-ascii 50)))
  (> (len category) u0)
)

;; Validates development phase is within allowed range
(define-private (is-valid-phase (phase uint))
  (and (>= phase phase-discovery) (<= phase phase-market-approved))
)

;; Validates trial phase is within clinical trial range
(define-private (is-valid-trial-phase (phase uint))
  (and (>= phase phase-clinical-i) (<= phase phase-clinical-iii))
)

;; Validates patent duration is within system limits
(define-private (is-valid-patent (blocks uint))
  (and (> blocks u0) (<= blocks max-patent-blocks))
)

;; Validates participant count is within trial limits
(define-private (is-valid-participant-count (count uint))
  (and (> count u0) (<= count max-participants))
)

;; Validates monetary amount is within system limits
(define-private (is-valid-amount (amount uint))
  (and (> amount u0) (<= amount max-funding-microstx))
)

;; Validates drug ID exists in registry
(define-private (is-valid-drug-id (id uint))
  (and (> id u0) (<= id (var-get drug-counter)))
)

;; Validates trial ID exists in registry
(define-private (is-valid-trial-id (id uint))
  (and (> id u0) (<= id (var-get trial-counter)))
)

;; Validates research data ID exists in registry
(define-private (is-valid-data-id (id uint))
  (and (> id u0) (<= id (var-get data-counter)))
)

;; Validates submission ID exists in registry
(define-private (is-valid-submission-id (id uint))
  (and (> id u0) (<= id (var-get submission-counter)))
)

;; Validates cryptographic hash is not zero
(define-private (is-valid-hash (hash (buff 32)))
  (not (is-eq hash 0x0000000000000000000000000000000000000000000000000000000000000000))
)

;; Grants researcher authorization to a principal address
(define-public (authorize-researcher (address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-address address) ERR-INVALID-ADDRESS)
    (ok (map-set researcher-access address true))
  )
)

;; Grants regulatory authority authorization to a principal address
(define-public (authorize-regulator (address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-address address) ERR-INVALID-ADDRESS)
    (ok (map-set regulator-access address true))
  )
)

;; Checks if caller has researcher privileges
(define-private (has-researcher-access (address principal))
  (default-to false (map-get? researcher-access address))
)

;; Checks if caller has regulatory authority privileges
(define-private (has-regulator-access (address principal))
  (default-to false (map-get? regulator-access address))
)

;; Registers a new pharmaceutical compound in the development pipeline
(define-public (register-drug (drug-name (string-ascii 100)) (patent-duration uint))
  (let
    (
      (new-id (+ (var-get drug-counter) u1))
      (current-block block-height)
    )
    (asserts! (has-researcher-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-name drug-name) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-patent patent-duration) ERR-INVALID-PARAMETERS)
    (asserts! (is-none (map-get? drug-registry { drug-id: new-id })) ERR-ALREADY-EXISTS)
    
    (map-set drug-registry
      { drug-id: new-id }
      {
        name: drug-name,
        lead-developer: tx-sender,
        phase: phase-discovery,
        total-funding: u0,
        patent-expiry: (+ current-block patent-duration),
        approved: false,
        created-at: current-block
      }
    )
    (var-set drug-counter new-id)
    (ok new-id)
  )
)

;; Submits research data with cryptographic hash for verification
(define-public (submit-research (drug-id uint) (hash (buff 32)))
  (let
    (
      (new-id (+ (var-get data-counter) u1))
      (drug-info (unwrap! (map-get? drug-registry { drug-id: drug-id }) ERR-DRUG-NOT-FOUND))
    )
    (asserts! (has-researcher-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-drug-id drug-id) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-hash hash) ERR-INVALID-PARAMETERS)
    
    (map-set research-registry
      { data-id: new-id }
      {
        drug-id: drug-id,
        researcher: tx-sender,
        data-hash: hash,
        submitted-at: block-height,
        verified: false
      }
    )
    (var-set data-counter new-id)
    (ok new-id)
  )
)

;; Verifies submitted research data after peer review
(define-public (verify-research (data-id uint))
  (let
    (
      (data-info (unwrap! (map-get? research-registry { data-id: data-id }) ERR-DRUG-NOT-FOUND))
    )
    (asserts! (has-researcher-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-data-id data-id) ERR-INVALID-PARAMETERS)
    (asserts! (not (get verified data-info)) ERR-INVALID-TRANSITION)
    
    (map-set research-registry
      { data-id: data-id }
      (merge data-info { verified: true })
    )
    (ok true)
  )
)

;; Initiates a new clinical trial for a drug compound
(define-public (start-trial (drug-id uint) (trial-phase uint) (participant-count uint) (trial-budget uint))
  (let
    (
      (new-id (+ (var-get trial-counter) u1))
      (drug-info (unwrap! (map-get? drug-registry { drug-id: drug-id }) ERR-DRUG-NOT-FOUND))
    )
    (asserts! (has-researcher-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get lead-developer drug-info) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-drug-id drug-id) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-trial-phase trial-phase) ERR-INVALID-PHASE)
    (asserts! (is-valid-participant-count participant-count) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-amount trial-budget) ERR-INVALID-PARAMETERS)
    (asserts! (>= (get total-funding drug-info) trial-budget) ERR-INSUFFICIENT-FUNDS)
    
    (map-set trial-registry
      { trial-id: new-id }
      {
        drug-id: drug-id,
        phase: trial-phase,
        participants: participant-count,
        status: status-active,
        started-at: block-height,
        completed-at: none,
        results: none,
        budget: trial-budget
      }
    )
    (var-set trial-counter new-id)
    (ok new-id)
  )
)

;; Completes a clinical trial and records results
(define-public (complete-trial (trial-id uint) (trial-results (string-ascii 500)))
  (let
    (
      (trial-info (unwrap! (map-get? trial-registry { trial-id: trial-id }) ERR-DRUG-NOT-FOUND))
      (drug-info (unwrap! (map-get? drug-registry { drug-id: (get drug-id trial-info) }) ERR-DRUG-NOT-FOUND))
    )
    (asserts! (has-researcher-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get lead-developer drug-info) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-trial-id trial-id) ERR-INVALID-PARAMETERS)
    (asserts! (> (len trial-results) u0) ERR-INVALID-PARAMETERS)
    (asserts! (is-eq (get status trial-info) status-active) ERR-INVALID-TRANSITION)
    
    (map-set trial-registry
      { trial-id: trial-id }
      (merge trial-info {
        status: status-completed,
        completed-at: (some block-height),
        results: (some trial-results)
      })
    )
    (ok true)
  )
)

;; Records investment contribution for drug development
(define-public (invest (drug-id uint) (investment-amount uint))
  (let
    (
      (new-id (+ (var-get round-counter) u1))
      (drug-info (unwrap! (map-get? drug-registry { drug-id: drug-id }) ERR-DRUG-NOT-FOUND))
    )
    (asserts! (is-valid-drug-id drug-id) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-amount investment-amount) ERR-INVALID-PARAMETERS)
    
    (map-set funding-registry
      { round-id: new-id }
      {
        drug-id: drug-id,
        amount: investment-amount,
        investor: tx-sender,
        phase-at-investment: (get phase drug-info),
        invested-at: block-height
      }
    )
    
    (map-set drug-registry
      { drug-id: drug-id }
      (merge drug-info {
        total-funding: (+ (get total-funding drug-info) investment-amount)
      })
    )
    
    (var-set round-counter new-id)
    (ok new-id)
  )
)

;; Advances drug to next development phase
(define-public (advance-phase (drug-id uint))
  (let
    (
      (drug-info (unwrap! (map-get? drug-registry { drug-id: drug-id }) ERR-DRUG-NOT-FOUND))
      (current-phase (get phase drug-info))
      (next-phase (+ current-phase u1))
    )
    (asserts! (has-researcher-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get lead-developer drug-info) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-drug-id drug-id) ERR-INVALID-PARAMETERS)
    (asserts! (<= next-phase phase-market-approved) ERR-INVALID-PHASE)
    
    (map-set drug-registry
      { drug-id: drug-id }
      (merge drug-info { phase: next-phase })
    )
    (ok next-phase)
  )
)

;; Submits drug for regulatory approval review
(define-public (submit-for-approval (drug-id uint) (submission-category (string-ascii 50)))
  (let
    (
      (new-id (+ (var-get submission-counter) u1))
      (drug-info (unwrap! (map-get? drug-registry { drug-id: drug-id }) ERR-DRUG-NOT-FOUND))
    )
    (asserts! (has-researcher-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get lead-developer drug-info) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-drug-id drug-id) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-category submission-category) ERR-INVALID-PARAMETERS)
    (asserts! (>= (get phase drug-info) phase-regulatory-review) ERR-INVALID-PHASE)
    
    (map-set submission-registry
      { submission-id: new-id }
      {
        drug-id: drug-id,
        category: submission-category,
        submitted-at: block-height,
        approved: false,
        reviewer: tx-sender
      }
    )
    (var-set submission-counter new-id)
    (ok new-id)
  )
)

;; Approves regulatory submission and updates drug status
(define-public (approve-submission (submission-id uint))
  (let
    (
      (submission-info (unwrap! (map-get? submission-registry { submission-id: submission-id }) ERR-DRUG-NOT-FOUND))
      (drug-info (unwrap! (map-get? drug-registry { drug-id: (get drug-id submission-info) }) ERR-DRUG-NOT-FOUND))
    )
    (asserts! (has-regulator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-submission-id submission-id) ERR-INVALID-PARAMETERS)
    (asserts! (not (get approved submission-info)) ERR-INVALID-TRANSITION)
    
    (map-set submission-registry
      { submission-id: submission-id }
      (merge submission-info {
        approved: true,
        reviewer: tx-sender
      })
    )
    
    (map-set drug-registry
      { drug-id: (get drug-id submission-info) }
      (merge drug-info {
        approved: true,
        phase: phase-market-approved
      })
    )
    (ok true)
  )
)

;; Retrieves complete drug information by ID
(define-read-only (get-drug (drug-id uint))
  (map-get? drug-registry { drug-id: drug-id })
)

;; Retrieves complete trial information by ID
(define-read-only (get-trial (trial-id uint))
  (map-get? trial-registry { trial-id: trial-id })
)

;; Retrieves research data information by ID
(define-read-only (get-research (data-id uint))
  (map-get? research-registry { data-id: data-id })
)

;; Retrieves funding round information by ID
(define-read-only (get-funding (round-id uint))
  (map-get? funding-registry { round-id: round-id })
)

;; Retrieves regulatory submission information by ID
(define-read-only (get-submission (submission-id uint))
  (map-get? submission-registry { submission-id: submission-id })
)

;; Returns total number of registered drugs
(define-read-only (get-drug-count)
  (var-get drug-counter)
)

;; Returns total number of clinical trials
(define-read-only (get-trial-count)
  (var-get trial-counter)
)

;; Checks if drug has received regulatory approval
(define-read-only (is-approved (drug-id uint))
  (match (map-get? drug-registry { drug-id: drug-id })
    drug-info (get approved drug-info)
    false
  )
)

;; Gets current development phase for a drug
(define-read-only (get-drug-phase (drug-id uint))
  (match (map-get? drug-registry { drug-id: drug-id })
    drug-info (some (get phase drug-info))
    none
  )
)

;; Gets total accumulated funding for a drug
(define-read-only (get-drug-funding (drug-id uint))
  (match (map-get? drug-registry { drug-id: drug-id })
    drug-info (some (get total-funding drug-info))
    none
  )
)