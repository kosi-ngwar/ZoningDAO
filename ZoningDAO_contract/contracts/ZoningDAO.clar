;; title: ZoningDAO
;; version: 1.0.0
;; summary: Municipal zoning protocol with stakeholder approval mechanism
;; description: A decentralized autonomous organization for managing municipal zoning proposals
;; with multi-stakeholder voting and approval workflows

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-closed (err u105))
(define-constant err-proposal-active (err u106))
(define-constant err-insufficient-approvals (err u107))
(define-constant err-not-stakeholder (err u108))

;; Voting threshold (percentage of stakeholders required to approve)
(define-constant voting-threshold u60) ;; 60% approval required

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var stakeholder-counter uint u0)

;; data maps

;; Stakeholder registry
(define-map stakeholders
    principal
    {
        registered: bool,
        stakeholder-type: (string-ascii 20), ;; "resident", "business", "municipal"
        registration-block: uint
    }
)

;; Zoning proposals
(define-map proposals
    uint ;; proposal-id
    {
        proposer: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        zone-id: (string-ascii 50),
        proposed-zoning: (string-ascii 50), ;; e.g., "residential", "commercial", "industrial"
        created-at: uint,
        voting-ends-at: uint,
        votes-for: uint,
        votes-against: uint,
        status: (string-ascii 20), ;; "active", "approved", "rejected", "executed"
        executed: bool
    }
)

;; Track votes by proposal and voter
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool, ;; true = for, false = against
        voted-at: uint
    }
)

;; public functions

;; Register as a stakeholder
(define-public (register-stakeholder (stakeholder-type (string-ascii 20)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? stakeholders caller)) err-already-exists)
        (map-set stakeholders caller {
            registered: true,
            stakeholder-type: stakeholder-type,
            registration-block: stacks-block-height
        })
        (var-set stakeholder-counter (+ (var-get stakeholder-counter) u1))
        (ok true)
    )
)

;; Create a new zoning proposal
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
    (zone-id (string-ascii 50))
    (proposed-zoning (string-ascii 50))
    (voting-period uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (caller tx-sender)
            (stakeholder-info (map-get? stakeholders caller))
        )
        ;; Verify caller is a registered stakeholder
        (asserts! (is-some stakeholder-info) err-not-stakeholder)

        ;; Create the proposal
        (map-set proposals proposal-id {
            proposer: caller,
            title: title,
            description: description,
            zone-id: zone-id,
            proposed-zoning: proposed-zoning,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height voting-period),
            votes-for: u0,
            votes-against: u0,
            status: "active",
            executed: false
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (stakeholder-info (unwrap! (map-get? stakeholders caller) err-not-stakeholder))
            (existing-vote (map-get? votes { proposal-id: proposal-id, voter: caller }))
        )
        ;; Check if already voted
        (asserts! (is-none existing-vote) err-already-voted)

        ;; Check if proposal is still active
        (asserts! (is-eq (get status proposal) "active") err-proposal-closed)

        ;; Check if voting period has not ended
        (asserts! (<= stacks-block-height (get voting-ends-at proposal)) err-proposal-closed)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: caller }
            { vote: vote-for, voted-at: stacks-block-height }
        )

        ;; Update vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) u1)
                    (get votes-for proposal)),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) u1))
            })
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-stakeholders (var-get stakeholder-counter))
            (approval-percentage (if (> total-votes u0)
                (/ (* (get votes-for proposal) u100) total-votes)
                u0))
        )
        ;; Check if voting period has ended
        (asserts! (> stacks-block-height (get voting-ends-at proposal)) err-proposal-active)

        ;; Check if proposal is still active
        (asserts! (is-eq (get status proposal) "active") err-proposal-closed)

        ;; Determine outcome based on threshold
        (if (>= approval-percentage voting-threshold)
            (begin
                (map-set proposals proposal-id (merge proposal { status: "approved" }))
                (ok "approved")
            )
            (begin
                (map-set proposals proposal-id (merge proposal { status: "rejected" }))
                (ok "rejected")
            )
        )
    )
)

;; Execute an approved proposal (contract owner only)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Only contract owner can execute
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Check if proposal is approved
        (asserts! (is-eq (get status proposal) "approved") err-insufficient-approvals)

        ;; Check if not already executed
        (asserts! (not (get executed proposal)) err-already-exists)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal {
                status: "executed",
                executed: true
            })
        )

        (ok true)
    )
)

;; Remove a stakeholder (contract owner only)
(define-public (remove-stakeholder (stakeholder principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? stakeholders stakeholder)) err-not-found)
        (map-delete stakeholders stakeholder)
        (var-set stakeholder-counter (- (var-get stakeholder-counter) u1))
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get stakeholder info
(define-read-only (get-stakeholder (stakeholder principal))
    (ok (map-get? stakeholders stakeholder))
)

;; Get vote for a specific proposal and voter
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Check if an address is a stakeholder
(define-read-only (is-stakeholder (address principal))
    (is-some (map-get? stakeholders address))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get total number of stakeholders
(define-read-only (get-stakeholder-count)
    (ok (var-get stakeholder-counter))
)

;; Get voting threshold
(define-read-only (get-voting-threshold)
    (ok voting-threshold)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)
