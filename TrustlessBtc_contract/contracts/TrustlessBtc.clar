;; TrustlessBtc - AMM Pool for Decentralized Synthetic Bitcoin
;; An automated market maker for synthetic BTC with minimized counterparty risk

;; traits
;;

;; token definitions
;; Fungible token for liquidity pool shares
(define-fungible-token pool-token)

;; Fungible token representing synthetic BTC
(define-fungible-token sbtc-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-slippage-too-high (err u103))
(define-constant err-pool-empty (err u104))
(define-constant err-minimum-liquidity (err u105))
(define-constant err-zero-liquidity (err u106))
(define-constant err-unauthorized (err u107))

;; Minimum liquidity locked permanently to prevent division by zero
(define-constant minimum-liquidity u1000)

;; Fee percentage (30 basis points = 0.3%)
(define-constant fee-basis-points u30)
(define-constant basis-points-divisor u10000)

;; data vars
(define-data-var stx-reserve uint u0)
(define-data-var sbtc-reserve uint u0)
(define-data-var total-pool-tokens uint u0)
(define-data-var pool-active bool true)
(define-data-var emergency-shutdown bool false)

;; data maps
;; Track user balances for synthetic BTC
(define-map user-sbtc-balance principal uint)

;; Track collateralization for synthetic BTC minting
(define-map collateral-locked principal uint)

;; private functions (defined before public functions to avoid circular dependencies)

;; Helper function for square root (simplified integer approximation)
;; Non-recursive implementation to avoid circular dependency issues
(define-private (sqrt-uint (n uint))
  (if (<= n u1)
    n
    (let
      (
        (guess-1 (/ (+ (/ n u2) (/ n (/ n u2))) u2))
        (guess-2 (/ (+ guess-1 (/ n guess-1)) u2))
        (guess-3 (/ (+ guess-2 (/ n guess-2)) u2))
        (guess-4 (/ (+ guess-3 (/ n guess-3)) u2))
        (guess-5 (/ (+ guess-4 (/ n guess-4)) u2))
        (guess-6 (/ (+ guess-5 (/ n guess-5)) u2))
        (guess-7 (/ (+ guess-6 (/ n guess-6)) u2))
        (guess-8 (/ (+ guess-7 (/ n guess-7)) u2))
        (guess-9 (/ (+ guess-8 (/ n guess-8)) u2))
        (guess-10 (/ (+ guess-9 (/ n guess-9)) u2))
      )
      guess-10
    )
  )
)

;; Helper function to find minimum of two values
(define-private (min (a uint) (b uint))
  (if (<= a b) a b)
)

;; public functions

;; Initialize the pool with initial liquidity
(define-public (initialize-pool (stx-amount uint) (sbtc-amount uint))
  (let
    (
      (pool-tokens (sqrt-uint (* stx-amount sbtc-amount)))
      (caller tx-sender)
    )
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (asserts! (> stx-amount u0) err-invalid-amount)
    (asserts! (> sbtc-amount u0) err-invalid-amount)
    (asserts! (is-eq (var-get total-pool-tokens) u0) err-unauthorized)
    (asserts! (>= pool-tokens minimum-liquidity) err-minimum-liquidity)

    ;; Lock STX in contract
    (try! (stx-transfer? stx-amount caller (as-contract tx-sender)))

    ;; Update reserves
    (var-set stx-reserve stx-amount)
    (var-set sbtc-reserve sbtc-amount)

    ;; Mint pool tokens (minus minimum liquidity locked forever)
    (try! (ft-mint? pool-token (- pool-tokens minimum-liquidity) caller))
    (var-set total-pool-tokens pool-tokens)

    ;; Mint synthetic BTC to caller
    (try! (ft-mint? sbtc-token sbtc-amount caller))
    (map-set user-sbtc-balance caller sbtc-amount)

    (ok pool-tokens)
  )
)

;; Add liquidity to the pool
(define-public (add-liquidity (stx-amount uint) (sbtc-amount uint) (min-liquidity-tokens uint))
  (let
    (
      (current-stx (var-get stx-reserve))
      (current-sbtc (var-get sbtc-reserve))
      (total-supply (var-get total-pool-tokens))
      (caller tx-sender)
      (liquidity-tokens (if (is-eq total-supply u0)
                          (sqrt-uint (* stx-amount sbtc-amount))
                          (min
                            (/ (* stx-amount total-supply) current-stx)
                            (/ (* sbtc-amount total-supply) current-sbtc)
                          )
                        ))
    )
    (asserts! (var-get pool-active) err-unauthorized)
    (asserts! (> stx-amount u0) err-invalid-amount)
    (asserts! (> sbtc-amount u0) err-invalid-amount)
    (asserts! (>= liquidity-tokens min-liquidity-tokens) err-slippage-too-high)
    (asserts! (> liquidity-tokens u0) err-zero-liquidity)

    ;; Transfer STX from caller
    (try! (stx-transfer? stx-amount caller (as-contract tx-sender)))

    ;; Burn synthetic BTC from caller
    (try! (ft-burn? sbtc-token sbtc-amount caller))

    ;; Update reserves
    (var-set stx-reserve (+ current-stx stx-amount))
    (var-set sbtc-reserve (+ current-sbtc sbtc-amount))

    ;; Mint pool tokens to caller
    (try! (ft-mint? pool-token liquidity-tokens caller))
    (var-set total-pool-tokens (+ total-supply liquidity-tokens))

    (ok liquidity-tokens)
  )
)

;; Remove liquidity from the pool
(define-public (remove-liquidity (liquidity-tokens uint) (min-stx uint) (min-sbtc uint))
  (let
    (
      (current-stx (var-get stx-reserve))
      (current-sbtc (var-get sbtc-reserve))
      (total-supply (var-get total-pool-tokens))
      (caller tx-sender)
      (stx-amount (/ (* liquidity-tokens current-stx) total-supply))
      (sbtc-amount (/ (* liquidity-tokens current-sbtc) total-supply))
    )
    (asserts! (> liquidity-tokens u0) err-invalid-amount)
    (asserts! (> total-supply u0) err-pool-empty)
    (asserts! (>= stx-amount min-stx) err-slippage-too-high)
    (asserts! (>= sbtc-amount min-sbtc) err-slippage-too-high)

    ;; Burn pool tokens from caller
    (try! (ft-burn? pool-token liquidity-tokens caller))

    ;; Update reserves
    (var-set stx-reserve (- current-stx stx-amount))
    (var-set sbtc-reserve (- current-sbtc sbtc-amount))
    (var-set total-pool-tokens (- total-supply liquidity-tokens))

    ;; Transfer STX to caller
    (try! (as-contract (stx-transfer? stx-amount tx-sender caller)))

    ;; Mint synthetic BTC to caller
    (try! (ft-mint? sbtc-token sbtc-amount caller))

    ;; Update user balance
    (map-set user-sbtc-balance caller
      (+ (default-to u0 (map-get? user-sbtc-balance caller)) sbtc-amount))

    (ok {stx: stx-amount, sbtc: sbtc-amount})
  )
)

;; Swap STX for synthetic BTC
(define-public (swap-stx-for-sbtc (stx-amount uint) (min-sbtc-out uint))
  (let
    (
      (current-stx (var-get stx-reserve))
      (current-sbtc (var-get sbtc-reserve))
      (caller tx-sender)
      (stx-after-fee (- stx-amount (/ (* stx-amount fee-basis-points) basis-points-divisor)))
      (sbtc-out (/ (* stx-after-fee current-sbtc) (+ current-stx stx-after-fee)))
    )
    (asserts! (var-get pool-active) err-unauthorized)
    (asserts! (not (var-get emergency-shutdown)) err-unauthorized)
    (asserts! (> stx-amount u0) err-invalid-amount)
    (asserts! (>= sbtc-out min-sbtc-out) err-slippage-too-high)
    (asserts! (> current-sbtc sbtc-out) err-insufficient-balance)

    ;; Transfer STX from caller
    (try! (stx-transfer? stx-amount caller (as-contract tx-sender)))

    ;; Update reserves
    (var-set stx-reserve (+ current-stx stx-amount))
    (var-set sbtc-reserve (- current-sbtc sbtc-out))

    ;; Mint synthetic BTC to caller
    (try! (ft-mint? sbtc-token sbtc-out caller))

    ;; Update user balance
    (map-set user-sbtc-balance caller
      (+ (default-to u0 (map-get? user-sbtc-balance caller)) sbtc-out))

    (ok sbtc-out)
  )
)

;; Swap synthetic BTC for STX
(define-public (swap-sbtc-for-stx (sbtc-amount uint) (min-stx-out uint))
  (let
    (
      (current-stx (var-get stx-reserve))
      (current-sbtc (var-get sbtc-reserve))
      (caller tx-sender)
      (sbtc-after-fee (- sbtc-amount (/ (* sbtc-amount fee-basis-points) basis-points-divisor)))
      (stx-out (/ (* sbtc-after-fee current-stx) (+ current-sbtc sbtc-after-fee)))
    )
    (asserts! (var-get pool-active) err-unauthorized)
    (asserts! (not (var-get emergency-shutdown)) err-unauthorized)
    (asserts! (> sbtc-amount u0) err-invalid-amount)
    (asserts! (>= stx-out min-stx-out) err-slippage-too-high)
    (asserts! (> current-stx stx-out) err-insufficient-balance)

    ;; Burn synthetic BTC from caller
    (try! (ft-burn? sbtc-token sbtc-amount caller))

    ;; Update reserves
    (var-set stx-reserve (- current-stx stx-out))
    (var-set sbtc-reserve (+ current-sbtc sbtc-amount))

    ;; Transfer STX to caller
    (try! (as-contract (stx-transfer? stx-out tx-sender caller)))

    ;; Update user balance
    (map-set user-sbtc-balance caller
      (- (default-to u0 (map-get? user-sbtc-balance caller)) sbtc-amount))

    (ok stx-out)
  )
)

;; Mint synthetic BTC with STX collateral (over-collateralized)
(define-public (mint-sbtc (stx-collateral uint) (sbtc-amount uint))
  (let
    (
      (caller tx-sender)
      (current-collateral (default-to u0 (map-get? collateral-locked caller)))
      ;; Require 150% collateralization ratio
      (required-collateral (/ (* sbtc-amount u150) u100))
    )
    (asserts! (var-get pool-active) err-unauthorized)
    (asserts! (>= stx-collateral required-collateral) err-insufficient-balance)
    (asserts! (> sbtc-amount u0) err-invalid-amount)

    ;; Lock STX collateral
    (try! (stx-transfer? stx-collateral caller (as-contract tx-sender)))

    ;; Update collateral tracking
    (map-set collateral-locked caller (+ current-collateral stx-collateral))

    ;; Mint synthetic BTC
    (try! (ft-mint? sbtc-token sbtc-amount caller))

    ;; Update reserves (add to sbtc reserve for liquidity)
    (var-set sbtc-reserve (+ (var-get sbtc-reserve) sbtc-amount))

    ;; Update user balance
    (map-set user-sbtc-balance caller
      (+ (default-to u0 (map-get? user-sbtc-balance caller)) sbtc-amount))

    (ok sbtc-amount)
  )
)

;; Burn synthetic BTC and unlock collateral
(define-public (burn-sbtc (sbtc-amount uint))
  (let
    (
      (caller tx-sender)
      (current-collateral (default-to u0 (map-get? collateral-locked caller)))
      ;; Calculate collateral to return (proportional)
      (collateral-to-return (/ (* current-collateral sbtc-amount)
                               (default-to u1 (map-get? user-sbtc-balance caller))))
    )
    (asserts! (> sbtc-amount u0) err-invalid-amount)
    (asserts! (>= current-collateral collateral-to-return) err-insufficient-balance)

    ;; Burn synthetic BTC
    (try! (ft-burn? sbtc-token sbtc-amount caller))

    ;; Update reserves
    (var-set sbtc-reserve (- (var-get sbtc-reserve) sbtc-amount))

    ;; Update collateral tracking
    (map-set collateral-locked caller (- current-collateral collateral-to-return))

    ;; Return STX collateral
    (try! (as-contract (stx-transfer? collateral-to-return tx-sender caller)))

    ;; Update user balance
    (map-set user-sbtc-balance caller
      (- (default-to u0 (map-get? user-sbtc-balance caller)) sbtc-amount))

    (ok collateral-to-return)
  )
)

;; Emergency shutdown (owner only)
(define-public (set-emergency-shutdown (shutdown bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set emergency-shutdown shutdown)
    (ok shutdown)
  )
)

;; Toggle pool active status (owner only)
(define-public (toggle-pool-active)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set pool-active (not (var-get pool-active)))
    (ok (var-get pool-active))
  )
)

;; read only functions

;; Get current reserves
(define-read-only (get-reserves)
  (ok {
    stx: (var-get stx-reserve),
    sbtc: (var-get sbtc-reserve),
    total-pool-tokens: (var-get total-pool-tokens)
  })
)

;; Get quote for STX to sBTC swap
(define-read-only (quote-stx-for-sbtc (stx-amount uint))
  (let
    (
      (current-stx (var-get stx-reserve))
      (current-sbtc (var-get sbtc-reserve))
      (stx-after-fee (- stx-amount (/ (* stx-amount fee-basis-points) basis-points-divisor)))
      (sbtc-out (/ (* stx-after-fee current-sbtc) (+ current-stx stx-after-fee)))
    )
    (ok sbtc-out)
  )
)

;; Get quote for sBTC to STX swap
(define-read-only (quote-sbtc-for-stx (sbtc-amount uint))
  (let
    (
      (current-stx (var-get stx-reserve))
      (current-sbtc (var-get sbtc-reserve))
      (sbtc-after-fee (- sbtc-amount (/ (* sbtc-amount fee-basis-points) basis-points-divisor)))
      (stx-out (/ (* sbtc-after-fee current-stx) (+ current-sbtc sbtc-after-fee)))
    )
    (ok stx-out)
  )
)

;; Get user's pool token balance
(define-read-only (get-pool-token-balance (user principal))
  (ok (ft-get-balance pool-token user))
)

;; Get user's synthetic BTC balance
(define-read-only (get-sbtc-balance (user principal))
  (ok (ft-get-balance sbtc-token user))
)

;; Get user's locked collateral
(define-read-only (get-collateral-locked (user principal))
  (ok (default-to u0 (map-get? collateral-locked user)))
)

;; Get pool status
(define-read-only (get-pool-status)
  (ok {
    active: (var-get pool-active),
    emergency-shutdown: (var-get emergency-shutdown)
  })
)

;; Calculate collateralization ratio for a user
(define-read-only (get-collateralization-ratio (user principal))
  (let
    (
      (collateral (default-to u0 (map-get? collateral-locked user)))
      (sbtc-balance (default-to u1 (map-get? user-sbtc-balance user)))
    )
    (ok (/ (* collateral u100) sbtc-balance))
  )
)
