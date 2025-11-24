;; -----------------------------------------------------------
;; Contract: onchain-intent-router.clar
;; Purpose:  Post and fulfill user-defined "intents" on-chain
;; Author:   west
;; -----------------------------------------------------------

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INTENT-NOT-FOUND (err u101))
(define-constant ERR-INTENT-EXPIRED (err u102))
(define-constant ERR-ALREADY-FULFILLED (err u103))
(define-constant ERR-INVALID-PROOF (err u104))

(define-constant MAX-DESCRIPTION-LEN u128)
(define-constant INTENT-LIFESPAN u720) ;; ~1 day in 6s block time

;; -----------------------------------------------------------
;; DATA MAPS
;; -----------------------------------------------------------

(define-map intents
  { id: uint }
  {
    owner: principal,
    description: (string-ascii 128),
    reward: uint,
    posted-at: uint,
    expires-at: uint,
    fulfilled: bool,
    solver: (optional principal),
    proof-hash: (optional (buff 32))
  }
)

;; global counter for IDs
(define-data-var intent-counter uint u0)

;; -----------------------------------------------------------
;; FUNCTIONS
;; -----------------------------------------------------------

;; Post a new intent with a bounty reward
(define-public (post-intent (description (string-ascii 128)))
  (let (
        (id (+ (var-get intent-counter) u1))
        (reward (stx-get-balance tx-sender))
      )
    (begin
      (if (< reward u1)
          (err u400) ;; need to attach STX
          (let (
                (now burn-block-height)
                (expires (+ now INTENT-LIFESPAN))
              )
            (begin
              (map-set intents { id: id } {
                owner: tx-sender,
                description: description,
                reward: reward,
                posted-at: now,
                expires-at: expires,
                fulfilled: false,
                solver: none,
                proof-hash: none
              })
              (var-set intent-counter id)
              (ok id)
            )
          )
      )
    )
  )
)

;; Solver fulfills an intent, submitting a proof hash
(define-public (fulfill-intent (id uint) (proof (buff 32)))
  (match (map-get? intents { id: id })
    intent
    (if (get fulfilled intent)
      ERR-ALREADY-FULFILLED
      (if (> burn-block-height (get expires-at intent))
        ERR-INTENT-EXPIRED
        (begin
          (map-set intents { id: id } {
            owner: (get owner intent),
            description: (get description intent),
            reward: (get reward intent),
            posted-at: (get posted-at intent),
            expires-at: (get expires-at intent),
            fulfilled: true,
            solver: (some tx-sender),
            proof-hash: (some proof)
          })
          (try! (stx-transfer? (get reward intent) (as-contract tx-sender) tx-sender))
          (ok true)
        )
      )
    )
    ERR-INTENT-NOT-FOUND
  )
)

;; Owner cancels expired intent
(define-public (cancel-intent (id uint))
  (match (map-get? intents { id: id })
    intent
    (if (is-eq (get owner intent) tx-sender)
      (if (or (get fulfilled intent) (< burn-block-height (get expires-at intent)))
        (err u400)
        (begin
          (map-delete intents { id: id })
          (try! (stx-transfer? (get reward intent) (as-contract tx-sender) tx-sender))
          (ok true)
        )
      )
      ERR-NOT-AUTHORIZED
    )
    ERR-INTENT-NOT-FOUND
  )
)

;; View an intent's details
(define-read-only (get-intent (id uint))
  (default-to { owner: tx-sender, description: "", reward: u0, posted-at: u0,
                expires-at: u0, fulfilled: false, solver: none, proof-hash: none }
              (map-get? intents { id: id }))
)
