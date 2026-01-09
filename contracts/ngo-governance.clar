;; NGO Governance DAO
;; A decentralized autonomous organization for managing nonprofit donations and expenditures

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-invalid-proposal (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-quorum-not-met (err u107))
(define-constant err-proposal-not-passed (err u108))
(define-constant err-already-executed (err u109))
(define-constant err-insufficient-tokens (err u110))
(define-constant err-invalid-amount (err u111))
(define-constant err-transfer-failed (err u112))
(define-constant err-invalid-vote (err u113))

;; Voting period in blocks (approximately 7 days)
(define-constant voting-period u1008)

;; Quorum percentage (50%)
(define-constant quorum-percentage u50)

;; Tokens per STX donated
(define-constant tokens-per-stx u100)

;; Minimum proposal amount
(define-constant min-proposal-amount u1000000)

;; Data Variables
(define-data-var proposal-count uint u0)
(define-data-var total-tokens uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-donations uint u0)

;; Data Maps
(define-map governance-tokens principal uint)
(define-map proposals
    uint
    {
        proposer: principal,
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        abstain-votes: uint,
        executed: bool,
        passed: bool,
        active: bool
    }
)

(define-map votes
    {proposal-id: uint, voter: principal}
    {vote-type: (string-ascii 10), token-weight: uint, block-height: uint}
)

(define-map donations
    {donor: principal, donation-id: uint}
    {amount: uint, block-height: uint, tokens-received: uint}
)

(define-map donor-donation-count principal uint)

;; Private Functions

(define-private (calculate-quorum (total-supply uint))
    (/ (* total-supply quorum-percentage) u100)
)

(define-private (has-quorum (yes-votes uint) (no-votes uint) (abstain-votes uint))
    (let
        (
            (total-votes (+ (+ yes-votes no-votes) abstain-votes))
            (required-quorum (calculate-quorum (var-get total-tokens)))
        )
        (>= total-votes required-quorum)
    )
)

(define-private (proposal-passed (yes-votes uint) (no-votes uint))
    (> yes-votes no-votes)
)

;; Read-only Functions

(define-read-only (get-balance (account principal))
    (default-to u0 (map-get? governance-tokens account))
)

(define-read-only (get-total-tokens)
    (var-get total-tokens)
)

(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

(define-read-only (get-total-donations)
    (var-get total-donations)
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-donation (donor principal) (donation-id uint))
    (map-get? donations {donor: donor, donation-id: donation-id})
)

(define-read-only (get-donor-donation-count (donor principal))
    (default-to u0 (map-get? donor-donation-count donor))
)

(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and 
            (get active proposal)
            (<= burn-block-height (get end-block proposal))
            (>= burn-block-height (get start-block proposal))
        )
        false
    )
)

(define-read-only (can-execute-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (not (get executed proposal))
            (> burn-block-height (get end-block proposal))
            (get active proposal)
        )
        false
    )
)

;; Public Functions

(define-public (mint-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (let
            (
                (current-balance (get-balance recipient))
                (new-balance (+ current-balance amount))
            )
            (map-set governance-tokens recipient new-balance)
            (var-set total-tokens (+ (var-get total-tokens) amount))
            (ok new-balance)
        )
    )
)

(define-public (transfer (recipient principal) (amount uint))
    (let
        (
            (sender-balance (get-balance tx-sender))
            (recipient-balance (get-balance recipient))
        )
        (asserts! (>= sender-balance amount) err-insufficient-tokens)
        (asserts! (> amount u0) err-invalid-amount)
        (map-set governance-tokens tx-sender (- sender-balance amount))
        (map-set governance-tokens recipient (+ recipient-balance amount))
        (ok true)
    )
)

(define-public (donate (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (let
            (
                (tokens-to-mint (* amount tokens-per-stx))
                (current-balance (get-balance tx-sender))
                (donation-id (get-donor-donation-count tx-sender))
            )
            (map-set governance-tokens tx-sender (+ current-balance tokens-to-mint))
            (var-set total-tokens (+ (var-get total-tokens) tokens-to-mint))
            (var-set treasury-balance (+ (var-get treasury-balance) amount))
            (var-set total-donations (+ (var-get total-donations) amount))
            (map-set donations 
                {donor: tx-sender, donation-id: donation-id}
                {amount: amount, block-height: burn-block-height, tokens-received: tokens-to-mint}
            )
            (map-set donor-donation-count tx-sender (+ donation-id u1))
            (ok tokens-to-mint)
        )
    )
)

(define-public (create-proposal (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (proposer-balance (get-balance tx-sender))
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block burn-block-height)
            (end-block (+ burn-block-height voting-period))
        )
        (asserts! (> proposer-balance u0) err-insufficient-tokens)
        (asserts! (>= amount min-proposal-amount) err-invalid-amount)
        (asserts! (<= amount (var-get treasury-balance)) err-insufficient-balance)
        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                recipient: recipient,
                amount: amount,
                description: description,
                start-block: start-block,
                end-block: end-block,
                yes-votes: u0,
                no-votes: u0,
                abstain-votes: u0,
                executed: false,
                passed: false,
                active: true
            }
        )
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

(define-public (vote (proposal-id uint) (vote-type (string-ascii 10)))
    (let
        (
            (voter-balance (get-balance tx-sender))
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (> voter-balance u0) err-insufficient-tokens)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)
        (asserts! (get active proposal) err-invalid-proposal)
        (asserts! (>= burn-block-height (get start-block proposal)) err-voting-closed)
        (asserts! (<= burn-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (or (or (is-eq vote-type "yes") (is-eq vote-type "no")) (is-eq vote-type "abstain")) err-invalid-vote)
        
        (map-set votes
            {proposal-id: proposal-id, voter: tx-sender}
            {vote-type: vote-type, token-weight: voter-balance, block-height: burn-block-height}
        )
        
        (if (is-eq vote-type "yes")
            (map-set proposals proposal-id (merge proposal {yes-votes: (+ (get yes-votes proposal) voter-balance)}))
            (if (is-eq vote-type "no")
                (map-set proposals proposal-id (merge proposal {no-votes: (+ (get no-votes proposal) voter-balance)}))
                (map-set proposals proposal-id (merge proposal {abstain-votes: (+ (get abstain-votes proposal) voter-balance)}))
            )
        )
        (ok true)
    )
)

(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (yes-votes (get yes-votes proposal))
            (no-votes (get no-votes proposal))
            (abstain-votes (get abstain-votes proposal))
        )
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (> burn-block-height (get end-block proposal)) err-voting-active)
        (asserts! (has-quorum yes-votes no-votes abstain-votes) err-quorum-not-met)
        
        (let
            (
                (passed (proposal-passed yes-votes no-votes))
            )
            (map-set proposals proposal-id (merge proposal {executed: true, passed: passed, active: false}))
            
            (if passed
                (begin
                    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
                    (var-set treasury-balance (- (var-get treasury-balance) (get amount proposal)))
                    (ok true)
                )
                (ok false)
            )
        )
    )
)

(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get proposer proposal)) err-owner-only)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (< burn-block-height (get start-block proposal)) err-voting-active)
        (map-set proposals proposal-id (merge proposal {active: false}))
        (ok true)
    )
)

