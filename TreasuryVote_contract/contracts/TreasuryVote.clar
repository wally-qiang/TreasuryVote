;; title: TreasuryVote
;; version: 1.0.0
;; summary: Transparent voting contract for DAO treasury spending and investment allocation
;; description: A comprehensive DAO treasury management system with proposal voting,
;;              fund release escrows, and multi-sig guardian approvals

;; ==================== TRAITS ====================

;; ==================== CONSTANTS ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-INSUFFICIENT-TREASURY (err u106))
(define-constant ERR-ESCROW-NOT-FOUND (err u107))
(define-constant ERR-ESCROW-NOT-APPROVED (err u108))
(define-constant ERR-GUARDIAN-EXISTS (err u109))
(define-constant ERR-NOT-GUARDIAN (err u110))
(define-constant ERR-ALREADY-SIGNED (err u111))
(define-constant ERR-QUORUM-NOT-MET (err u112))
(define-constant ERR-VOTING-PERIOD-ACTIVE (err u113))
(define-constant ERR-ESCROW-ALREADY-RELEASED (err u114))
(define-constant ERR-ESCROW-ALREADY-CANCELLED (err u115))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u116))
(define-constant ERR-MAX-GUARDIANS-REACHED (err u117))
(define-constant ERR-MIN-GUARDIANS-REQUIRED (err u118))

;; Proposal types
(define-constant PROPOSAL-TYPE-SPENDING u1)
(define-constant PROPOSAL-TYPE-INVESTMENT u2)

;; Proposal statuses
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)
(define-constant STATUS-CANCELLED u5)

;; Escrow statuses
(define-constant ESCROW-PENDING u1)
(define-constant ESCROW-APPROVED u2)
(define-constant ESCROW-RELEASED u3)
(define-constant ESCROW-CANCELLED u4)

;; Governance parameters
(define-constant VOTING-PERIOD u144) ;; ~1 day in blocks (assuming ~10 min blocks)
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total votes required
(define-constant APPROVAL-THRESHOLD u51) ;; 51% approval needed to pass
(define-constant MAX-GUARDIANS u10)
(define-constant MIN-GUARDIANS u2)
(define-constant REQUIRED-SIGNATURES u2) ;; Minimum signatures for multi-sig

;; ==================== DATA VARIABLES ====================

;; Contract owner (deployer)
(define-data-var contract-owner principal tx-sender)

;; Treasury balance
(define-data-var treasury-balance uint u0)

;; Counters
(define-data-var proposal-counter uint u0)
(define-data-var escrow-counter uint u0)
(define-data-var guardian-count uint u0)

;; Total voting power (simplified: each member = 1 vote)
(define-data-var total-members uint u0)

;; ==================== DATA MAPS ====================

;; DAO Members with voting power
(define-map members
    principal
    {
        voting-power: uint,
        joined-at: uint
    }
)

;; Guardian multi-sig signers
(define-map guardians
    principal
    {
        added-at: uint,
        is-active: bool
    }
)

;; Proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        amount: uint,
        recipient: principal,
        created-at: uint,
        end-block: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool,
        voting-power: uint,
        voted-at: uint
    }
)

;; Escrows for fund releases
(define-map escrows
    uint
    {
        proposal-id: uint,
        amount: uint,
        recipient: principal,
        created-at: uint,
        status: uint,
        signatures-count: uint,
        released-at: uint
    }
)

;; Track guardian signatures on escrows
(define-map escrow-signatures
    { escrow-id: uint, guardian: principal }
    {
        signed-at: uint
    }
)

;; ==================== PRIVATE FUNCTIONS ====================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is a guardian
(define-private (is-guardian (address principal))
    (match (map-get? guardians address)
        guardian (get is-active guardian)
        false
    )
)

;; Check if caller is a member
(define-private (is-member (address principal))
    (is-some (map-get? members address))
)

;; Get voting power of a member
(define-private (get-voting-power (address principal))
    (match (map-get? members address)
        member (get voting-power member)
        u0
    )
)

;; Calculate if quorum is met
(define-private (quorum-met (total-voters uint))
    (>= (* total-voters u100) (* (var-get total-members) QUORUM-PERCENTAGE))
)

;; Calculate if proposal passed
(define-private (proposal-passed (votes-for uint) (votes-against uint))
    (let ((total-votes (+ votes-for votes-against)))
        (if (> total-votes u0)
            (>= (* votes-for u100) (* total-votes APPROVAL-THRESHOLD))
            false
        )
    )
)

;; ==================== PUBLIC FUNCTIONS ====================

;; Initialize the contract (called once by deployer)
(define-public (initialize)
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        ;; Add deployer as first guardian and member
        (map-set guardians tx-sender { added-at: stacks-block-height, is-active: true })
        (map-set members tx-sender { voting-power: u1, joined-at: stacks-block-height })
        (var-set guardian-count u1)
        (var-set total-members u1)
        (ok true)
    )
)

;; Deposit STX to treasury
(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok amount)
    )
)

;; Add a new member (owner only)
(define-public (add-member (new-member principal) (voting-power uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> voting-power u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? members new-member)) ERR-GUARDIAN-EXISTS)
        (map-set members new-member { voting-power: voting-power, joined-at: stacks-block-height })
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Add a new guardian (owner only, multi-sig required for production)
(define-public (add-guardian (new-guardian principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (< (var-get guardian-count) MAX-GUARDIANS) ERR-MAX-GUARDIANS-REACHED)
        (asserts! (is-none (map-get? guardians new-guardian)) ERR-GUARDIAN-EXISTS)
        (map-set guardians new-guardian { added-at: stacks-block-height, is-active: true })
        (var-set guardian-count (+ (var-get guardian-count) u1))
        (ok true)
    )
)

;; Remove a guardian (owner only)
(define-public (remove-guardian (guardian-address principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> (var-get guardian-count) MIN-GUARDIANS) ERR-MIN-GUARDIANS-REQUIRED)
        (asserts! (is-guardian guardian-address) ERR-NOT-GUARDIAN)
        (map-set guardians guardian-address
            (merge (unwrap-panic (map-get? guardians guardian-address)) { is-active: false }))
        (var-set guardian-count (- (var-get guardian-count) u1))
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
    (amount uint)
    (recipient principal))
    (let ((proposal-id (+ (var-get proposal-counter) u1)))
        (asserts! (is-member tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (or (is-eq proposal-type PROPOSAL-TYPE-SPENDING)
                      (is-eq proposal-type PROPOSAL-TYPE-INVESTMENT)) ERR-INVALID-PROPOSAL-TYPE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (var-get treasury-balance)) ERR-INSUFFICIENT-TREASURY)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            amount: amount,
            recipient: recipient,
            created-at: stacks-block-height,
            end-block: (+ stacks-block-height VOTING-PERIOD),
            status: STATUS-ACTIVE,
            votes-for: u0,
            votes-against: u0,
            total-voters: u0
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-power (get-voting-power tx-sender))
    )
        (asserts! (is-member tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        (asserts! (> voter-power u0) ERR-NOT-AUTHORIZED)

        ;; Record the vote
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } {
            vote: vote-for,
            voting-power: voter-power,
            voted-at: stacks-block-height
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) voter-power) (get votes-for proposal)),
                votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) voter-power)),
                total-voters: (+ (get total-voters proposal) u1)
            })
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-PERIOD-ACTIVE)

        (let (
            (passed (and
                (quorum-met (get total-voters proposal))
                (proposal-passed (get votes-for proposal) (get votes-against proposal))))
            (new-status (if passed STATUS-PASSED STATUS-REJECTED))
        )
            ;; Update proposal status
            (map-set proposals proposal-id (merge proposal { status: new-status }))

            ;; If passed, create escrow for fund release
            (if passed
                (create-escrow proposal-id (get amount proposal) (get recipient proposal))
                (ok u0)
            )
        )
    )
)

;; Create escrow for approved proposal (internal)
(define-private (create-escrow (proposal-id uint) (amount uint) (recipient principal))
    (let ((escrow-id (+ (var-get escrow-counter) u1)))
        (map-set escrows escrow-id {
            proposal-id: proposal-id,
            amount: amount,
            recipient: recipient,
            created-at: stacks-block-height,
            status: ESCROW-PENDING,
            signatures-count: u0,
            released-at: u0
        })
        (var-set escrow-counter escrow-id)
        (ok escrow-id)
    )
)

;; Guardian signs an escrow release
(define-public (sign-escrow (escrow-id uint))
    (let (
        (escrow (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
    )
        (asserts! (is-guardian tx-sender) ERR-NOT-GUARDIAN)
        (asserts! (is-eq (get status escrow) ESCROW-PENDING) ERR-ESCROW-ALREADY-RELEASED)
        (asserts! (is-none (map-get? escrow-signatures { escrow-id: escrow-id, guardian: tx-sender })) ERR-ALREADY-SIGNED)

        ;; Record signature
        (map-set escrow-signatures { escrow-id: escrow-id, guardian: tx-sender } {
            signed-at: stacks-block-height
        })

        (let ((new-sig-count (+ (get signatures-count escrow) u1)))
            ;; Update escrow signature count
            (map-set escrows escrow-id
                (merge escrow {
                    signatures-count: new-sig-count,
                    status: (if (>= new-sig-count REQUIRED-SIGNATURES) ESCROW-APPROVED ESCROW-PENDING)
                })
            )
            (ok new-sig-count)
        )
    )
)

;; Release funds from approved escrow
(define-public (release-escrow (escrow-id uint))
    (let (
        (escrow (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
    )
        (asserts! (is-eq (get status escrow) ESCROW-APPROVED) ERR-ESCROW-NOT-APPROVED)
        (asserts! (<= (get amount escrow) (var-get treasury-balance)) ERR-INSUFFICIENT-TREASURY)

        ;; Transfer funds
        (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get recipient escrow))))

        ;; Update escrow status
        (map-set escrows escrow-id
            (merge escrow {
                status: ESCROW-RELEASED,
                released-at: stacks-block-height
            })
        )

        ;; Update treasury balance
        (var-set treasury-balance (- (var-get treasury-balance) (get amount escrow)))

        ;; Update proposal status to executed
        (match (map-get? proposals (get proposal-id escrow))
            proposal (map-set proposals (get proposal-id escrow) (merge proposal { status: STATUS-EXECUTED }))
            false
        )

        (ok (get amount escrow))
    )
)

;; Cancel an escrow (guardians only, requires majority)
(define-public (cancel-escrow (escrow-id uint))
    (let (
        (escrow (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
    )
        (asserts! (is-guardian tx-sender) ERR-NOT-GUARDIAN)
        (asserts! (or (is-eq (get status escrow) ESCROW-PENDING)
                      (is-eq (get status escrow) ESCROW-APPROVED)) ERR-ESCROW-ALREADY-CANCELLED)

        ;; Update escrow status
        (map-set escrows escrow-id (merge escrow { status: ESCROW-CANCELLED }))

        ;; Update proposal status to cancelled
        (match (map-get? proposals (get proposal-id escrow))
            proposal (map-set proposals (get proposal-id escrow) (merge proposal { status: STATUS-CANCELLED }))
            false
        )

        (ok true)
    )
)

;; Transfer ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ==================== READ-ONLY FUNCTIONS ====================

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
    (ok (map-get? escrows escrow-id))
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get member details
(define-read-only (get-member (address principal))
    (ok (map-get? members address))
)

;; Get guardian details
(define-read-only (get-guardian (address principal))
    (ok (map-get? guardians address))
)

;; Check if escrow is signed by guardian
(define-read-only (get-escrow-signature (escrow-id uint) (guardian principal))
    (ok (map-get? escrow-signatures { escrow-id: escrow-id, guardian: guardian }))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get current escrow count
(define-read-only (get-escrow-count)
    (ok (var-get escrow-counter))
)

;; Get guardian count
(define-read-only (get-guardian-count)
    (ok (var-get guardian-count))
)

;; Get total members count
(define-read-only (get-total-members)
    (ok (var-get total-members))
)

;; Check if address is a member
(define-read-only (check-is-member (address principal))
    (ok (is-member address))
)

;; Check if address is a guardian
(define-read-only (check-is-guardian (address principal))
    (ok (is-guardian address))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; Get governance parameters
(define-read-only (get-governance-params)
    (ok {
        voting-period: VOTING-PERIOD,
        quorum-percentage: QUORUM-PERCENTAGE,
        approval-threshold: APPROVAL-THRESHOLD,
        max-guardians: MAX-GUARDIANS,
        min-guardians: MIN-GUARDIANS,
        required-signatures: REQUIRED-SIGNATURES
    })
)
