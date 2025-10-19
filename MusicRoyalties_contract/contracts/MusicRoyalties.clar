;; title: MusicRoyalties
;; version: 1.0.0
;; summary: Multi-signature wallet for music royalty distribution
;; description: A smart contract that manages music royalties requiring approval from both artist and label

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-INITIALIZED (err u101))
(define-constant ERR-NOT-INITIALIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-APPROVED (err u106))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u107))
(define-constant ERR-NOT-ENOUGH-APPROVALS (err u108))
(define-constant ERR-TRANSFER-FAILED (err u109))

;; Data variables
(define-data-var contract-initialized bool false)
(define-data-var artist principal tx-sender)
(define-data-var label principal tx-sender)
(define-data-var proposal-nonce uint u0)

;; Data maps
(define-map proposals
    uint
    {
        recipient: principal,
        amount: uint,
        artist-approved: bool,
        label-approved: bool,
        executed: bool,
        created-by: principal,
        created-at: uint
    }
)

;; Initialize the contract with artist and label principals
(define-public (initialize (artist-principal principal) (label-principal principal))
    (begin
        (asserts! (not (var-get contract-initialized)) ERR-ALREADY-INITIALIZED)
        (asserts! (is-eq tx-sender (var-get artist)) ERR-NOT-AUTHORIZED)
        (var-set artist artist-principal)
        (var-set label label-principal)
        (var-set contract-initialized true)
        (ok true)
    )
)

;; Deposit royalties into the contract
(define-public (deposit (amount uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)

;; Create a withdrawal proposal
(define-public (create-proposal (recipient principal) (amount uint))
    (let
        (
            (current-nonce (var-get proposal-nonce))
            (sender tx-sender)
            (is-artist (is-eq sender (var-get artist)))
            (is-label (is-eq sender (var-get label)))
        )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or is-artist is-label) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) ERR-INSUFFICIENT-BALANCE)

        ;; Create proposal with automatic approval from creator
        (map-set proposals current-nonce
            {
                recipient: recipient,
                amount: amount,
                artist-approved: is-artist,
                label-approved: is-label,
                executed: false,
                created-by: sender,
                created-at: stacks-block-height
            }
        )
        (var-set proposal-nonce (+ current-nonce u1))
        (ok current-nonce)
    )
)

;; Approve a proposal
(define-public (approve-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (sender tx-sender)
            (is-artist (is-eq sender (var-get artist)))
            (is-label (is-eq sender (var-get label)))
        )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or is-artist is-label) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

        ;; Check if already approved by this signer
        (asserts!
            (if is-artist
                (not (get artist-approved proposal))
                (not (get label-approved proposal))
            )
            ERR-ALREADY-APPROVED
        )

        ;; Update approval status
        (map-set proposals proposal-id
            (merge proposal
                {
                    artist-approved: (if is-artist true (get artist-approved proposal)),
                    label-approved: (if is-label true (get label-approved proposal))
                }
            )
        )
        (ok true)
    )
)

;; Execute a proposal that has been approved by both parties
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
        (asserts! (get artist-approved proposal) ERR-NOT-ENOUGH-APPROVALS)
        (asserts! (get label-approved proposal) ERR-NOT-ENOUGH-APPROVALS)
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) (get amount proposal)) ERR-INSUFFICIENT-BALANCE)

        ;; Execute the transfer
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { executed: true })
        )
        (ok true)
    )
)

;; Read-only functions

;; Get contract balance
(define-read-only (get-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get artist principal
(define-read-only (get-artist)
    (ok (var-get artist))
)

;; Get label principal
(define-read-only (get-label)
    (ok (var-get label))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

;; Check if contract is initialized
(define-read-only (is-initialized)
    (ok (var-get contract-initialized))
)

;; Check if a proposal is fully approved
(define-read-only (is-proposal-approved (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (and (get artist-approved proposal) (get label-approved proposal)))
        (ok false)
    )
)
