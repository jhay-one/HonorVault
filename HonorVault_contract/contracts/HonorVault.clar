;; title: HonorVault
;; version: 1.0.0
;; summary: Merit-based voting contract for industry honors and professional achievement recognition
;; description: A decentralized platform for creating nomination pools, submitting nominees,
;;              and enabling community-driven winner selection through transparent voting.

;; ========================================
;; CONSTANTS
;; ========================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_POOL_NOT_FOUND (err u101))
(define-constant ERR_POOL_ALREADY_EXISTS (err u102))
(define-constant ERR_NOMINEE_NOT_FOUND (err u103))
(define-constant ERR_NOMINEE_ALREADY_EXISTS (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_POOL_NOT_ACTIVE (err u106))
(define-constant ERR_POOL_STILL_ACTIVE (err u107))
(define-constant ERR_INVALID_POOL_PARAMS (err u108))
(define-constant ERR_VOTING_ENDED (err u109))
(define-constant ERR_VOTING_NOT_STARTED (err u110))
(define-constant ERR_WINNER_ALREADY_SELECTED (err u111))
(define-constant ERR_NO_NOMINEES (err u112))
(define-constant ERR_SELF_NOMINATION_NOT_ALLOWED (err u113))

;; Pool status constants
(define-constant POOL_STATUS_ACTIVE u1)
(define-constant POOL_STATUS_VOTING u2)
(define-constant POOL_STATUS_COMPLETED u3)

;; ========================================
;; DATA VARIABLES
;; ========================================

;; Counter for unique pool IDs
(define-data-var pool-id-counter uint u0)

;; ========================================
;; DATA MAPS
;; ========================================

;; Nomination pools
(define-map pools
    uint ;; pool-id
    {
        creator: principal,
        name: (string-ascii 64),
        description: (string-ascii 256),
        category: (string-ascii 32),
        status: uint,
        nomination-start: uint,
        nomination-end: uint,
        voting-start: uint,
        voting-end: uint,
        nominee-count: uint,
        total-votes: uint,
        winner: (optional principal)
    }
)

;; Nominees in each pool
(define-map nominees
    { pool-id: uint, nominee: principal }
    {
        nominator: principal,
        name: (string-ascii 64),
        achievement: (string-ascii 256),
        votes: uint,
        nomination-block: uint
    }
)

;; Track all nominee addresses for a pool (for iteration)
(define-map pool-nominees
    { pool-id: uint, index: uint }
    principal
)

;; Voter tracking to prevent double voting
(define-map voter-records
    { pool-id: uint, voter: principal }
    { nominee: principal, vote-block: uint }
)

;; User participation tracking
(define-map user-nominations
    principal
    (list 50 uint)  ;; list of pool IDs where user was nominated
)

;; Pool creator tracking
(define-map creator-pools
    principal
    (list 50 uint)  ;; list of pool IDs created by user
)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

;; Get current block height
(define-private (get-current-block)
    stacks-block-height
)

;; Check if pool is in nomination phase
(define-private (is-nomination-phase (pool-data {
        creator: principal,
        name: (string-ascii 64),
        description: (string-ascii 256),
        category: (string-ascii 32),
        status: uint,
        nomination-start: uint,
        nomination-end: uint,
        voting-start: uint,
        voting-end: uint,
        nominee-count: uint,
        total-votes: uint,
        winner: (optional principal)
    }))
    (let ((current-block (get-current-block)))
        (and
            (>= current-block (get nomination-start pool-data))
            (<= current-block (get nomination-end pool-data))
            (is-eq (get status pool-data) POOL_STATUS_ACTIVE)
        )
    )
)

;; Check if pool is in voting phase
(define-private (is-voting-phase (pool-data {
        creator: principal,
        name: (string-ascii 64),
        description: (string-ascii 256),
        category: (string-ascii 32),
        status: uint,
        nomination-start: uint,
        nomination-end: uint,
        voting-start: uint,
        voting-end: uint,
        nominee-count: uint,
        total-votes: uint,
        winner: (optional principal)
    }))
    (let ((current-block (get-current-block)))
        (and
            (>= current-block (get voting-start pool-data))
            (<= current-block (get voting-end pool-data))
            (or
                (is-eq (get status pool-data) POOL_STATUS_ACTIVE)
                (is-eq (get status pool-data) POOL_STATUS_VOTING)
            )
        )
    )
)

;; Check if voting has ended
(define-private (has-voting-ended (pool-data {
        creator: principal,
        name: (string-ascii 64),
        description: (string-ascii 256),
        category: (string-ascii 32),
        status: uint,
        nomination-start: uint,
        nomination-end: uint,
        voting-start: uint,
        voting-end: uint,
        nominee-count: uint,
        total-votes: uint,
        winner: (optional principal)
    }))
    (> (get-current-block) (get voting-end pool-data))
)

;; ========================================
;; PUBLIC FUNCTIONS
;; ========================================

;; Create a new nomination pool
(define-public (create-pool
    (name (string-ascii 64))
    (description (string-ascii 256))
    (category (string-ascii 32))
    (nomination-start uint)
    (nomination-end uint)
    (voting-start uint)
    (voting-end uint))
    (let (
        (new-pool-id (+ (var-get pool-id-counter) u1))
        (creator tx-sender)
    )
        ;; Validate parameters
        (asserts! (< nomination-start nomination-end) ERR_INVALID_POOL_PARAMS)
        (asserts! (<= nomination-end voting-start) ERR_INVALID_POOL_PARAMS)
        (asserts! (< voting-start voting-end) ERR_INVALID_POOL_PARAMS)

        ;; Create the pool
        (map-set pools new-pool-id {
            creator: creator,
            name: name,
            description: description,
            category: category,
            status: POOL_STATUS_ACTIVE,
            nomination-start: nomination-start,
            nomination-end: nomination-end,
            voting-start: voting-start,
            voting-end: voting-end,
            nominee-count: u0,
            total-votes: u0,
            winner: none
        })

        ;; Update counter
        (var-set pool-id-counter new-pool-id)

        ;; Track creator's pools
        (match (map-get? creator-pools creator)
            existing-pools (map-set creator-pools creator (unwrap! (as-max-len? (append existing-pools new-pool-id) u50) ERR_INVALID_POOL_PARAMS))
            (map-set creator-pools creator (list new-pool-id))
        )

        (ok new-pool-id)
    )
)

;; Nominate a professional for an honor
(define-public (nominate
    (pool-id uint)
    (nominee principal)
    (nominee-name (string-ascii 64))
    (achievement (string-ascii 256)))
    (let (
        (pool-data (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND))
        (nominator tx-sender)
        (current-nominee-count (get nominee-count pool-data))
    )
        ;; Validate nomination phase
        (asserts! (is-nomination-phase pool-data) ERR_POOL_NOT_ACTIVE)

        ;; Prevent self-nomination
        (asserts! (not (is-eq nominator nominee)) ERR_SELF_NOMINATION_NOT_ALLOWED)

        ;; Check nominee doesn't already exist in this pool
        (asserts! (is-none (map-get? nominees { pool-id: pool-id, nominee: nominee })) ERR_NOMINEE_ALREADY_EXISTS)

        ;; Add nominee
        (map-set nominees
            { pool-id: pool-id, nominee: nominee }
            {
                nominator: nominator,
                name: nominee-name,
                achievement: achievement,
                votes: u0,
                nomination-block: (get-current-block)
            }
        )

        ;; Track nominee in pool list
        (map-set pool-nominees
            { pool-id: pool-id, index: current-nominee-count }
            nominee
        )

        ;; Update pool nominee count
        (map-set pools pool-id (merge pool-data { nominee-count: (+ current-nominee-count u1) }))

        ;; Track user nominations
        (match (map-get? user-nominations nominee)
            existing-nominations (map-set user-nominations nominee (unwrap! (as-max-len? (append existing-nominations pool-id) u50) ERR_INVALID_POOL_PARAMS))
            (map-set user-nominations nominee (list pool-id))
        )

        (ok true)
    )
)

;; Cast a vote for a nominee
(define-public (vote (pool-id uint) (nominee principal))
    (let (
        (pool-data (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND))
        (nominee-data (unwrap! (map-get? nominees { pool-id: pool-id, nominee: nominee }) ERR_NOMINEE_NOT_FOUND))
        (voter tx-sender)
    )
        ;; Validate voting phase
        (asserts! (is-voting-phase pool-data) ERR_POOL_NOT_ACTIVE)

        ;; Check voter hasn't already voted in this pool
        (asserts! (is-none (map-get? voter-records { pool-id: pool-id, voter: voter })) ERR_ALREADY_VOTED)

        ;; Record vote
        (map-set voter-records
            { pool-id: pool-id, voter: voter }
            { nominee: nominee, vote-block: (get-current-block) }
        )

        ;; Update nominee vote count
        (map-set nominees
            { pool-id: pool-id, nominee: nominee }
            (merge nominee-data { votes: (+ (get votes nominee-data) u1) })
        )

        ;; Update pool total votes and status
        (map-set pools pool-id (merge pool-data {
            total-votes: (+ (get total-votes pool-data) u1),
            status: POOL_STATUS_VOTING
        }))

        (ok true)
    )
)

;; Select winner (can be called by anyone after voting ends)
(define-public (select-winner (pool-id uint))
    (let (
        (pool-data (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND))
    )
        ;; Validate voting has ended
        (asserts! (has-voting-ended pool-data) ERR_POOL_STILL_ACTIVE)

        ;; Check winner hasn't already been selected
        (asserts! (is-none (get winner pool-data)) ERR_WINNER_ALREADY_SELECTED)

        ;; Check there are nominees
        (asserts! (> (get nominee-count pool-data) u0) ERR_NO_NOMINEES)

        ;; Find winner (nominee with most votes)
        (let (
            (winner-principal (find-winner pool-id (get nominee-count pool-data)))
        )
            ;; Update pool with winner
            (map-set pools pool-id (merge pool-data {
                status: POOL_STATUS_COMPLETED,
                winner: (some winner-principal)
            }))

            (ok winner-principal)
        )
    )
)

;; Helper function to find winner by iterating through nominees
(define-private (find-winner (pool-id uint) (nominee-count uint))
    (let (
        (first-nominee (default-to tx-sender (map-get? pool-nominees { pool-id: pool-id, index: u0 })))
        (result (fold check-higher-votes
            (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19)
            { pool-id: pool-id, max-votes: u0, winner: first-nominee, count: nominee-count }
        ))
    )
        (get winner result)
    )
)

;; Fold helper to check each nominee's votes
(define-private (check-higher-votes
    (index uint)
    (state { pool-id: uint, max-votes: uint, winner: principal, count: uint }))
    (if (>= index (get count state))
        state
        (match (map-get? pool-nominees { pool-id: (get pool-id state), index: index })
            nominee-principal
            (match (map-get? nominees { pool-id: (get pool-id state), nominee: nominee-principal })
                nominee-data
                (if (> (get votes nominee-data) (get max-votes state))
                    (merge state { max-votes: (get votes nominee-data), winner: nominee-principal })
                    state
                )
                state
            )
            state
        )
    )
)

;; Update pool status (admin function)
(define-public (update-pool-status (pool-id uint) (new-status uint))
    (let (
        (pool-data (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND))
    )
        ;; Only creator or contract owner can update status
        (asserts! (or
            (is-eq tx-sender (get creator pool-data))
            (is-eq tx-sender CONTRACT_OWNER)
        ) ERR_NOT_AUTHORIZED)

        (map-set pools pool-id (merge pool-data { status: new-status }))
        (ok true)
    )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

;; Get pool details
(define-read-only (get-pool (pool-id uint))
    (map-get? pools pool-id)
)

;; Get nominee details
(define-read-only (get-nominee (pool-id uint) (nominee principal))
    (map-get? nominees { pool-id: pool-id, nominee: nominee })
)

;; Get voter record
(define-read-only (get-vote (pool-id uint) (voter principal))
    (map-get? voter-records { pool-id: pool-id, voter: voter })
)

;; Check if user has voted in a pool
(define-read-only (has-voted (pool-id uint) (voter principal))
    (is-some (map-get? voter-records { pool-id: pool-id, voter: voter }))
)

;; Get nominee at specific index in pool
(define-read-only (get-pool-nominee-at (pool-id uint) (index uint))
    (map-get? pool-nominees { pool-id: pool-id, index: index })
)

;; Get current pool count
(define-read-only (get-pool-count)
    (var-get pool-id-counter)
)

;; Get user's nominations
(define-read-only (get-user-nominations (user principal))
    (default-to (list) (map-get? user-nominations user))
)

;; Get pools created by user
(define-read-only (get-creator-pools (creator principal))
    (default-to (list) (map-get? creator-pools creator))
)

;; Check if pool is in nomination phase
(define-read-only (is-pool-in-nomination-phase (pool-id uint))
    (match (map-get? pools pool-id)
        pool-data (is-nomination-phase pool-data)
        false
    )
)

;; Check if pool is in voting phase
(define-read-only (is-pool-in-voting-phase (pool-id uint))
    (match (map-get? pools pool-id)
        pool-data (is-voting-phase pool-data)
        false
    )
)

;; Get pool winner
(define-read-only (get-pool-winner (pool-id uint))
    (match (map-get? pools pool-id)
        pool-data (get winner pool-data)
        none
    )
)

;; Get pool statistics
(define-read-only (get-pool-stats (pool-id uint))
    (match (map-get? pools pool-id)
        pool-data (some {
            nominee-count: (get nominee-count pool-data),
            total-votes: (get total-votes pool-data),
            status: (get status pool-data),
            has-winner: (is-some (get winner pool-data))
        })
        none
    )
)
