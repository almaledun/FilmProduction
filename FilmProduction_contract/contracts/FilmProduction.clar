;; title: FilmProduction
;; version: 1.0.0
;; summary: Multi-signature wallet for movie financing
;; description: A smart contract that manages film production funds requiring approval from producer, director, and investor

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-INITIALIZED (err u101))
(define-constant ERR-NOT-INITIALIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-ALREADY-SIGNED (err u104))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u105))
(define-constant ERR-PROPOSAL-EXPIRED (err u106))
(define-constant ERR-PROPOSAL-EXECUTED (err u107))
(define-constant ERR-INSUFFICIENT-SIGNATURES (err u108))
(define-constant ERR-INSUFFICIENT-BALANCE (err u109))
(define-constant ERR-INVALID-ROLE (err u110))

;; Data variables
(define-data-var producer principal tx-sender)
(define-data-var director principal tx-sender)
(define-data-var investor principal tx-sender)
(define-data-var contract-initialized bool false)
(define-data-var proposal-counter uint u0)
(define-data-var contract-balance uint u0)

;; Data maps
(define-map proposals
    uint
    {
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        created-at: uint,
        executed: bool,
        producer-signed: bool,
        director-signed: bool,
        investor-signed: bool
    }
)

(define-map deposits
    principal
    uint
)

;; Private functions

;; Check if caller is one of the authorized roles
(define-private (is-authorized (caller principal))
    (or
        (is-eq caller (var-get producer))
        (or
            (is-eq caller (var-get director))
            (is-eq caller (var-get investor))
        )
    )
)

;; Get signature count for a proposal
(define-private (get-signature-count (proposal-id uint))
    (let
        (
            (proposal-data (unwrap! (map-get? proposals proposal-id) u0))
        )
        (+
            (if (get producer-signed proposal-data) u1 u0)
            (+
                (if (get director-signed proposal-data) u1 u0)
                (if (get investor-signed proposal-data) u1 u0)
            )
        )
    )
)

;; Check if all three signatures are present
(define-private (has-all-signatures (proposal-id uint))
    (is-eq (get-signature-count proposal-id) u3)
)

;; Public functions

;; Initialize the contract with producer, director, and investor
(define-public (initialize (new-producer principal) (new-director principal) (new-investor principal))
    (begin
        (asserts! (not (var-get contract-initialized)) ERR-ALREADY-INITIALIZED)
        (asserts! (is-eq tx-sender (var-get producer)) ERR-NOT-AUTHORIZED)
        (var-set producer new-producer)
        (var-set director new-director)
        (var-set investor new-investor)
        (var-set contract-initialized true)
        (ok true)
    )
)

;; Deposit funds into the contract
(define-public (deposit (amount uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set contract-balance (+ (var-get contract-balance) amount))
        (map-set deposits tx-sender
            (+ (default-to u0 (map-get? deposits tx-sender)) amount)
        )
        (ok true)
    )
)

;; Create a spending proposal
(define-public (create-proposal (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
        )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (var-get contract-balance)) ERR-INSUFFICIENT-BALANCE)

        (map-set proposals proposal-id
            {
                recipient: recipient,
                amount: amount,
                description: description,
                created-at: block-height,
                executed: false,
                producer-signed: (is-eq tx-sender (var-get producer)),
                director-signed: (is-eq tx-sender (var-get director)),
                investor-signed: (is-eq tx-sender (var-get investor))
            }
        )
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Sign a proposal
(define-public (sign-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (caller tx-sender)
        )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-authorized caller) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-EXECUTED)

        (if (is-eq caller (var-get producer))
            (begin
                (asserts! (not (get producer-signed proposal)) ERR-ALREADY-SIGNED)
                (map-set proposals proposal-id (merge proposal { producer-signed: true }))
                (ok true)
            )
            (if (is-eq caller (var-get director))
                (begin
                    (asserts! (not (get director-signed proposal)) ERR-ALREADY-SIGNED)
                    (map-set proposals proposal-id (merge proposal { director-signed: true }))
                    (ok true)
                )
                (if (is-eq caller (var-get investor))
                    (begin
                        (asserts! (not (get investor-signed proposal)) ERR-ALREADY-SIGNED)
                        (map-set proposals proposal-id (merge proposal { investor-signed: true }))
                        (ok true)
                    )
                    ERR-INVALID-ROLE
                )
            )
        )
    )
)

;; Execute a proposal once all signatures are collected
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-EXECUTED)
        (asserts! (has-all-signatures proposal-id) ERR-INSUFFICIENT-SIGNATURES)
        (asserts! (<= (get amount proposal) (var-get contract-balance)) ERR-INSUFFICIENT-BALANCE)

        ;; Transfer funds
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Update contract balance
        (var-set contract-balance (- (var-get contract-balance) (get amount proposal)))

        ;; Mark proposal as executed
        (map-set proposals proposal-id (merge proposal { executed: true }))

        (ok true)
    )
)

;; Read-only functions

;; Get producer address
(define-read-only (get-producer)
    (ok (var-get producer))
)

;; Get director address
(define-read-only (get-director)
    (ok (var-get director))
)

;; Get investor address
(define-read-only (get-investor)
    (ok (var-get investor))
)

;; Get contract balance
(define-read-only (get-balance)
    (ok (var-get contract-balance))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get deposit amount for a principal
(define-read-only (get-deposit (depositor principal))
    (ok (default-to u0 (map-get? deposits depositor)))
)

;; Check if contract is initialized
(define-read-only (is-initialized)
    (ok (var-get contract-initialized))
)

;; Get number of signatures for a proposal
(define-read-only (get-signatures (proposal-id uint))
    (ok (get-signature-count proposal-id))
)
