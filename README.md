# TrustlessBtc

An automated market maker (AMM) pool for decentralized synthetic Bitcoin custody models, minimizing counterparty risk on the Stacks blockchain.

## Overview

TrustlessBtc is a smart contract written in Clarity that provides a trustless AMM for synthetic Bitcoin (sBTC). The contract enables users to mint synthetic BTC with over-collateralized positions, swap between STX and sBTC, and provide liquidity to earn fees. The system is designed to minimize counterparty risk through transparent, on-chain mechanisms.

## Features

- **Automated Market Maker (AMM)**: Constant product formula (x * y = k) for efficient token swaps
- **Synthetic Bitcoin (sBTC)**: Fungible token representing synthetic BTC backed by STX collateral
- **Over-Collateralized Minting**: Mint sBTC with 150% STX collateralization ratio
- **Liquidity Provision**: Add and remove liquidity to earn trading fees
- **Low Trading Fees**: 0.3% (30 basis points) fee on all swaps
- **Pool Token System**: LP tokens represent proportional ownership of the liquidity pool
- **Emergency Controls**: Owner-controlled emergency shutdown and pool activation toggles
- **Slippage Protection**: Minimum output parameters on all swaps and liquidity operations
- **Real-time Quotes**: Read-only functions for price discovery before executing trades

## Technical Specifications

### Blockchain
- **Network**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Token Standards
- **Pool Tokens**: Fungible token (FT) representing liquidity provider shares
- **Synthetic BTC (sBTC)**: Fungible token (FT) representing synthetic Bitcoin

### AMM Parameters
- **Trading Fee**: 0.3% (30 basis points)
- **Minimum Liquidity**: 1,000 units (permanently locked on initialization)
- **Collateralization Ratio**: 150% (for sBTC minting)
- **Price Formula**: Constant product (x * y = k)

### Contract Constants

```clarity
contract-owner              ; Contract deployer address
minimum-liquidity: 1000     ; Minimum liquidity locked permanently
fee-basis-points: 30        ; Trading fee (0.3%)
basis-points-divisor: 10000 ; Divisor for percentage calculations
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-insufficient-balance | Insufficient balance for operation |
| u102 | err-invalid-amount | Invalid amount (zero or negative) |
| u103 | err-slippage-too-high | Slippage exceeds maximum tolerance |
| u104 | err-pool-empty | Pool has no liquidity |
| u105 | err-minimum-liquidity | Minimum liquidity requirement not met |
| u106 | err-zero-liquidity | Calculated liquidity is zero |
| u107 | err-unauthorized | Unauthorized operation |

## Installation

### Prerequisites

- Node.js (v16 or higher)
- [Clarinet](https://github.com/hirosystems/clarinet) (Stacks smart contract development tool)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TrustlessBtc
```

2. Navigate to the contract directory:
```bash
cd TrustlessBtc_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Initialize Pool (Owner Only)

Initialize the liquidity pool with initial reserves:

```clarity
(contract-call? .TrustlessBtc initialize-pool u1000000 u500000)
```

- Parameters: `stx-amount`, `sbtc-amount`
- Returns: Pool tokens minted
- Restrictions: Only contract owner, can only be called once

### Add Liquidity

Provide liquidity to the pool and receive LP tokens:

```clarity
(contract-call? .TrustlessBtc add-liquidity u100000 u50000 u1000)
```

- Parameters: `stx-amount`, `sbtc-amount`, `min-liquidity-tokens`
- Returns: Liquidity tokens minted
- Note: Amounts should maintain pool ratio for optimal capital efficiency

### Remove Liquidity

Burn LP tokens to withdraw proportional reserves:

```clarity
(contract-call? .TrustlessBtc remove-liquidity u5000 u90000 u45000)
```

- Parameters: `liquidity-tokens`, `min-stx`, `min-sbtc`
- Returns: `{stx: uint, sbtc: uint}`
- Note: Set minimum values to protect against slippage

### Swap STX for sBTC

Exchange STX for synthetic Bitcoin:

```clarity
(contract-call? .TrustlessBtc swap-stx-for-sbtc u100000 u45000)
```

- Parameters: `stx-amount`, `min-sbtc-out`
- Returns: Amount of sBTC received
- Fee: 0.3% deducted from input amount

### Swap sBTC for STX

Exchange synthetic Bitcoin for STX:

```clarity
(contract-call? .TrustlessBtc swap-sbtc-for-stx u50000 u95000)
```

- Parameters: `sbtc-amount`, `min-stx-out`
- Returns: Amount of STX received
- Fee: 0.3% deducted from input amount

### Mint sBTC (Over-Collateralized)

Create synthetic Bitcoin by locking STX collateral:

```clarity
(contract-call? .TrustlessBtc mint-sbtc u150000 u100000)
```

- Parameters: `stx-collateral`, `sbtc-amount`
- Returns: Amount of sBTC minted
- Collateral Requirement: 150% of sBTC value
- Example: To mint 100,000 sBTC, lock at least 150,000 STX

### Burn sBTC

Burn synthetic Bitcoin to unlock collateral:

```clarity
(contract-call? .TrustlessBtc burn-sbtc u50000)
```

- Parameters: `sbtc-amount`
- Returns: Amount of STX collateral returned
- Note: Returns proportional amount of locked collateral

### Get Price Quotes (Read-Only)

Query swap prices before execution:

```clarity
;; Quote STX to sBTC
(contract-call? .TrustlessBtc quote-stx-for-sbtc u100000)

;; Quote sBTC to STX
(contract-call? .TrustlessBtc quote-sbtc-for-stx u50000)
```

### Check Pool Reserves (Read-Only)

View current pool state:

```clarity
(contract-call? .TrustlessBtc get-reserves)
```

Returns:
```clarity
{
  stx: uint,
  sbtc: uint,
  total-pool-tokens: uint
}
```

### Check User Balances (Read-Only)

```clarity
;; Pool token balance
(contract-call? .TrustlessBtc get-pool-token-balance tx-sender)

;; sBTC balance
(contract-call? .TrustlessBtc get-sbtc-balance tx-sender)

;; Locked collateral
(contract-call? .TrustlessBtc get-collateral-locked tx-sender)

;; Collateralization ratio
(contract-call? .TrustlessBtc get-collateralization-ratio tx-sender)
```

### Check Pool Status (Read-Only)

```clarity
(contract-call? .TrustlessBtc get-pool-status)
```

Returns:
```clarity
{
  active: bool,
  emergency-shutdown: bool
}
```

## Contract Functions Documentation

### Public Functions

#### initialize-pool
```clarity
(define-public (initialize-pool (stx-amount uint) (sbtc-amount uint)))
```
Initializes the liquidity pool with initial reserves. Can only be called once by the contract owner.

#### add-liquidity
```clarity
(define-public (add-liquidity (stx-amount uint) (sbtc-amount uint) (min-liquidity-tokens uint)))
```
Adds liquidity to the pool. Users provide STX and burn sBTC to receive pool tokens.

#### remove-liquidity
```clarity
(define-public (remove-liquidity (liquidity-tokens uint) (min-stx uint) (min-sbtc uint)))
```
Removes liquidity from the pool. Burns pool tokens to receive proportional STX and sBTC.

#### swap-stx-for-sbtc
```clarity
(define-public (swap-stx-for-sbtc (stx-amount uint) (min-sbtc-out uint)))
```
Swaps STX for synthetic Bitcoin using the AMM formula. 0.3% fee applied.

#### swap-sbtc-for-stx
```clarity
(define-public (swap-sbtc-for-stx (sbtc-amount uint) (min-stx-out uint)))
```
Swaps synthetic Bitcoin for STX using the AMM formula. 0.3% fee applied.

#### mint-sbtc
```clarity
(define-public (mint-sbtc (stx-collateral uint) (sbtc-amount uint)))
```
Mints synthetic Bitcoin by locking STX collateral at 150% collateralization ratio.

#### burn-sbtc
```clarity
(define-public (burn-sbtc (sbtc-amount uint)))
```
Burns synthetic Bitcoin to unlock proportional STX collateral.

#### set-emergency-shutdown
```clarity
(define-public (set-emergency-shutdown (shutdown bool)))
```
Enables or disables emergency shutdown mode. Owner only.

#### toggle-pool-active
```clarity
(define-public (toggle-pool-active))
```
Toggles the pool active status. Owner only.

### Read-Only Functions

#### get-reserves
```clarity
(define-read-only (get-reserves))
```
Returns current pool reserves and total pool tokens.

#### quote-stx-for-sbtc
```clarity
(define-read-only (quote-stx-for-sbtc (stx-amount uint)))
```
Calculates expected sBTC output for given STX input (including fees).

#### quote-sbtc-for-stx
```clarity
(define-read-only (quote-sbtc-for-stx (sbtc-amount uint)))
```
Calculates expected STX output for given sBTC input (including fees).

#### get-pool-token-balance
```clarity
(define-read-only (get-pool-token-balance (user principal)))
```
Returns user's pool token (LP token) balance.

#### get-sbtc-balance
```clarity
(define-read-only (get-sbtc-balance (user principal)))
```
Returns user's synthetic Bitcoin balance.

#### get-collateral-locked
```clarity
(define-read-only (get-collateral-locked (user principal)))
```
Returns amount of STX collateral locked by user for sBTC minting.

#### get-pool-status
```clarity
(define-read-only (get-pool-status))
```
Returns pool active status and emergency shutdown state.

#### get-collateralization-ratio
```clarity
(define-read-only (get-collateralization-ratio (user principal)))
```
Calculates user's current collateralization ratio as a percentage.

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and initialize the contract:
```clarity
;; Contract is automatically deployed in console
;; Initialize with initial liquidity
(contract-call? .TrustlessBtc initialize-pool u10000000 u5000000)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the pool after deployment using the contract owner account

### Mainnet Deployment

1. Review and audit all contract code thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Ensure contract owner wallet is properly secured

4. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

5. Initialize the pool with production-ready initial liquidity

6. Verify contract deployment on Stacks Explorer

## Security Notes

### Smart Contract Security

- **Owner Privileges**: The contract owner can toggle pool status and emergency shutdown. Ensure the owner key is properly secured using hardware wallets or multi-sig solutions.

- **Over-Collateralization**: sBTC minting requires 150% collateralization to protect against price volatility and maintain system solvency.

- **Slippage Protection**: All user-facing functions include minimum output parameters to protect against front-running and sandwich attacks.

- **Permanent Liquidity Lock**: The first 1,000 pool tokens are permanently locked to prevent division by zero attacks.

- **Emergency Shutdown**: Owner can halt swaps in case of critical vulnerabilities while still allowing liquidity removal.

### AMM Risks

- **Impermanent Loss**: Liquidity providers face impermanent loss risk when token prices diverge. This is inherent to all AMM designs.

- **Price Impact**: Large trades experience significant price impact due to the constant product formula. Check quotes before executing trades.

- **Collateralization Risk**: Users must maintain adequate collateralization ratios. Currently, the contract does not implement liquidation mechanisms for under-collateralized positions.

### Audit Status

This contract has not been formally audited. Users should:
- Review all code before interacting with the contract
- Start with small amounts to test functionality
- Understand the risks of DeFi protocols
- Never invest more than you can afford to lose

### Best Practices

1. **Always Use Slippage Protection**: Set reasonable minimum output parameters on all swaps and liquidity operations

2. **Check Quotes First**: Use read-only quote functions before executing trades

3. **Monitor Collateralization**: Regularly check your collateralization ratio if you've minted sBTC

4. **Verify Pool Status**: Check pool status before trading to ensure the pool is active

5. **Test on Testnet**: Always test integrations on testnet before mainnet deployment

### Known Limitations

- No automated liquidation mechanism for under-collateralized positions
- Pool ratios can be skewed if large amounts of sBTC are minted without corresponding STX being added to reserves
- Integer arithmetic may result in rounding errors for very small amounts
- No oracle integration for external price feeds

### Reporting Vulnerabilities

If you discover a security vulnerability, please report it responsibly:
- Do not disclose publicly until patched
- Contact the development team directly
- Provide detailed reproduction steps
- Allow reasonable time for fixes to be implemented

## License

This project is provided as-is for educational and development purposes. Review all code thoroughly before deployment to production environments.

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## Support

For questions, issues, or feature requests:
- Open an issue on the project repository
- Review existing documentation and tests
- Check Clarity language documentation at [clarity-lang.org](https://clarity-lang.org)

## Resources

- [Stacks Blockchain](https://www.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
