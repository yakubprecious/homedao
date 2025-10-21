;; HomeDAO Housing Cooperative Smart Contract
;; A decentralized housing cooperative platform for shared property ownership

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-MEMBER-NOT-FOUND (err u101))
(define-constant ERR-MEMBER-ALREADY-EXISTS (err u102))
(define-constant ERR-PROPERTY-NOT-FOUND (err u103))
(define-constant ERR-PROPERTY-ALREADY-EXISTS (err u104))
(define-constant ERR-INSUFFICIENT-CONTRIBUTION (err u105))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u106))
(define-constant ERR-PROPOSAL-EXPIRED (err u107))
(define-constant ERR-ALREADY-VOTED (err u108))
(define-constant ERR-INVALID-INPUT (err u109))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u110))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u111))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-CONTRIBUTION u100000) ;; Minimum contribution in microSTX
(define-constant VOTING-PERIOD u144) ;; Voting period in blocks (approximately 24 hours)
(define-constant QUORUM-PERCENTAGE u51) ;; 51% quorum requirement

;; Data variables
(define-data-var next-property-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var total-members uint u0)
(define-data-var total-contributions uint u0)

;; Data structures
(define-map members 
  principal 
  {
    join-date: uint,
    total-contributions: uint,
    voting-power: uint,
    active: bool,
    member-type: (string-ascii 20)
  }
)

(define-map properties 
  uint 
  {
    address: (string-ascii 100),
    description: (string-ascii 200),
    total-value: uint,
    total-contributions: uint,
    created-at: uint,
    active: bool,
    maintenance-fee: uint
  }
)

(define-map property-ownership 
  { property-id: uint, member: principal }
  {
    contribution-amount: uint,
    ownership-percentage: uint,
    join-date: uint
  }
)

(define-map proposals 
  uint 
  {
    creator: principal,
    title: (string-ascii 50),
    description: (string-ascii 200),
    property-id: (optional uint),
    amount: (optional uint),
    voting-deadline: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    proposal-type: (string-ascii 20)
  }
)

(define-map votes 
  { proposal-id: uint, voter: principal }
  {
    vote: bool,
    voting-power: uint,
    timestamp: uint
  }
)

(define-map member-property-contributions
  { member: principal, property-id: uint }
  uint
)

;; Member management functions
(define-public (register-member (member-type (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? members caller)) ERR-MEMBER-ALREADY-EXISTS)
    (asserts! (> (len member-type) u0) ERR-INVALID-INPUT)
    (map-set members caller {
      join-date: stacks-block-height,
      total-contributions: u0,
      voting-power: u1,
      active: true,
      member-type: member-type
    })
    (var-set total-members (+ (var-get total-members) u1))
    (ok caller)
  )
)

(define-public (update-member-info (member-type (string-ascii 20)))
  (let ((caller tx-sender)
        (member-data (unwrap! (map-get? members caller) ERR-MEMBER-NOT-FOUND)))
    (asserts! (> (len member-type) u0) ERR-INVALID-INPUT)
    (map-set members caller
      (merge member-data { member-type: member-type })
    )
    (ok true)
  )
)

(define-read-only (get-member (member principal))
  (map-get? members member)
)

(define-read-only (is-member (member principal))
  (is-some (map-get? members member))
)

;; Property management functions
(define-public (add-property (address (string-ascii 100)) 
                            (description (string-ascii 200)) 
                            (total-value uint)
                            (maintenance-fee uint))
  (let ((property-id (var-get next-property-id))
        (caller tx-sender))
    (asserts! (is-some (map-get? members caller)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len address) u0) ERR-INVALID-INPUT)
    (asserts! (> total-value u0) ERR-INVALID-INPUT)
    (asserts! (is-none (get-property-by-address address)) ERR-PROPERTY-ALREADY-EXISTS)
    
    (map-set properties property-id {
      address: address,
      description: description,
      total-value: total-value,
      total-contributions: u0,
      created-at: stacks-block-height,
      active: true,
      maintenance-fee: maintenance-fee
    })
    (var-set next-property-id (+ property-id u1))
    (ok property-id)
  )
)

(define-public (contribute-to-property (property-id uint) (amount uint))
  (let ((caller tx-sender)
        (property-data (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
        (member-data (unwrap! (map-get? members caller) ERR-MEMBER-NOT-FOUND))
        (current-contribution (default-to u0 (map-get? member-property-contributions {member: caller, property-id: property-id})))
        (new-total-contributions (+ (get total-contributions property-data) amount))
        (ownership-percentage (/ (* (+ current-contribution amount) u10000) (get total-value property-data))))
    
    (asserts! (>= amount MIN-CONTRIBUTION) ERR-INSUFFICIENT-CONTRIBUTION)
    (asserts! (get active property-data) ERR-INVALID-INPUT)
    
    ;; Update property contributions
    (map-set properties property-id
      (merge property-data { total-contributions: new-total-contributions })
    )
    
    ;; Update member contributions
    (map-set members caller
      (merge member-data { 
        total-contributions: (+ (get total-contributions member-data) amount),
        voting-power: (+ (get voting-power member-data) (/ amount u100000))
      })
    )
    
    ;; Update property ownership
    (map-set property-ownership 
      { property-id: property-id, member: caller }
      {
        contribution-amount: (+ current-contribution amount),
        ownership-percentage: ownership-percentage,
        join-date: stacks-block-height
      }
    )
    
    ;; Update member property contributions tracking
    (map-set member-property-contributions 
      {member: caller, property-id: property-id}
      (+ current-contribution amount)
    )
    
    (var-set total-contributions (+ (var-get total-contributions) amount))
    (ok ownership-percentage)
  )
)

(define-read-only (get-property-info (property-id uint))
  (map-get? properties property-id)
)

(define-read-only (get-property-ownership (property-id uint) (member principal))
  (map-get? property-ownership { property-id: property-id, member: member })
)

;; Governance functions
(define-public (create-proposal (title (string-ascii 50))
                               (description (string-ascii 200))
                               (proposal-type (string-ascii 20))
                               (property-id (optional uint))
                               (amount (optional uint)))
  (let ((proposal-id (var-get next-proposal-id))
        (caller tx-sender))
    (asserts! (is-some (map-get? members caller)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    
    (map-set proposals proposal-id {
      creator: caller,
      title: title,
      description: description,
      property-id: property-id,
      amount: amount,
      voting-deadline: (+ stacks-block-height VOTING-PERIOD),
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      proposal-type: proposal-type
    })
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let ((caller tx-sender)
        (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (member-data (unwrap! (map-get? members caller) ERR-MEMBER-NOT-FOUND))
        (voting-power (get voting-power member-data)))
    
    (asserts! (<= stacks-block-height (get voting-deadline proposal-data)) ERR-PROPOSAL-EXPIRED)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) ERR-ALREADY-VOTED)
    (asserts! (get active member-data) ERR-NOT-AUTHORIZED)
    
    ;; Record the vote
    (map-set votes 
      { proposal-id: proposal-id, voter: caller }
      {
        vote: vote,
        voting-power: voting-power,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update proposal vote counts
    (if vote
      (map-set proposals proposal-id
        (merge proposal-data { yes-votes: (+ (get yes-votes proposal-data) voting-power) })
      )
      (map-set proposals proposal-id
        (merge proposal-data { no-votes: (+ (get no-votes proposal-data) voting-power) })
      )
    )
    
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let ((proposal-data (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (get yes-votes proposal-data) (get no-votes proposal-data)))
        (total-voting-power (get-total-voting-power)))
    
    (asserts! (> stacks-block-height (get voting-deadline proposal-data)) ERR-PROPOSAL-EXPIRED)
    (asserts! (not (get executed proposal-data)) ERR-PROPOSAL-ALREADY-EXECUTED)
    
    ;; Check quorum and approval
    (asserts! (>= (* total-votes u100) (* total-voting-power QUORUM-PERCENTAGE)) ERR-PROPOSAL-NOT-APPROVED)
    (asserts! (> (get yes-votes proposal-data) (get no-votes proposal-data)) ERR-PROPOSAL-NOT-APPROVED)
    
    ;; Mark as executed
    (map-set proposals proposal-id
      (merge proposal-data { executed: true })
    )
    
    (ok true)
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Financial functions
(define-public (collect-maintenance-fee (property-id uint) (from-member principal))
  (let ((property-data (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
        (ownership-data (unwrap! (map-get? property-ownership { property-id: property-id, member: from-member }) ERR-MEMBER-NOT-FOUND))
        (fee-amount (/ (* (get maintenance-fee property-data) (get ownership-percentage ownership-data)) u10000)))
    
    (asserts! (is-some (map-get? members tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (> fee-amount u0) ERR-INVALID-INPUT)
    
    ;; Transfer maintenance fee (simplified - in real implementation would use STX transfer)
    (ok fee-amount)
  )
)

(define-public (distribute-revenue (property-id uint) (total-revenue uint))
  (let ((property-data (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND)))
    (asserts! (is-some (map-get? members tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (> total-revenue u0) ERR-INVALID-INPUT)
    
    ;; Revenue distribution logic (simplified)
    (ok total-revenue)
  )
)

;; Helper functions
(define-read-only (get-property-by-address (address (string-ascii 100)))
  (let ((property-id u1))
    (if (is-eq (default-to "" (get address (map-get? properties property-id))) address)
      (some property-id)
      none
    )
  )
)

(define-read-only (get-total-voting-power)
  (fold + 
    (list u1 u1 u1 u1 u1) ;; Simplified - in real implementation would iterate through all members
    u0
  )
)

(define-read-only (get-contract-stats)
  {
    total-members: (var-get total-members),
    total-contributions: (var-get total-contributions),
    next-property-id: (var-get next-property-id),
    next-proposal-id: (var-get next-proposal-id)
  }
)

;; Member contribution history
(define-read-only (get-member-contribution (member principal) (property-id uint))
  (default-to u0 (map-get? member-property-contributions {member: member, property-id: property-id}))
)

;; title: housing-coop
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

