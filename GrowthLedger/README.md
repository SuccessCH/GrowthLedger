# GrowthLedger - Progressive Asset Accumulation System

A Clarity smart contract for the Stacks blockchain that enables structured wealth building through milestone-based savings accounts with automated tracking and reward mechanisms.

## Overview

GrowthLedger provides a decentralized savings platform where users can create personalized growth accounts with specific financial milestones. The contract features automated deposit tracking, progress monitoring, and an administrative reward system to incentivize consistent saving behavior.

## Key Features

### Account Management
- **Create Growth Accounts**: Users can establish individual savings accounts with custom names and milestone targets
- **Flexible Configuration**: Set personalized deposit amounts and frequency intervals
- **Compound Interest Toggle**: Optional feature to enable automated reinvestment of rewards
- **Account Lock/Unlock**: Toggle account status to prevent or allow deposits

### Financial Operations
- **Secure Deposits**: Transfer STX tokens into your growth account with full blockchain transparency
- **Controlled Withdrawals**: Access accumulated funds with a configurable withdrawal fee (default: 1%)
- **Milestone Tracking**: Real-time calculation of progress toward savings goals
- **Activity Logging**: Complete transaction history for all deposits, withdrawals, and rewards

### Reward System
- **Admin Rewards**: Contract administrators can award bonus credits to active savers
- **Performance Incentives**: Reward consistent contributors to encourage saving habits
- **Transparent Tracking**: All rewards are logged and reflected in holder statistics

## Contract Architecture

### Data Structures

**Growth Accounts Map**
```clarity
{ holder: principal } → {
  account-name: string,
  milestone-target: uint,
  accumulated-balance: uint,
  deposit-amount: uint,
  deposit-frequency-blocks: uint,
  last-deposit-block: uint,
  account-created-block: uint,
  account-active: bool,
  compound-interest-enabled: bool
}
```

**Holder Statistics**
- Total deposited amount
- Total withdrawn amount
- Cumulative reward credits received

**Activity Log**
- Timestamped transaction records
- Activity type classification (deposit/milestone/reward)
- Complete audit trail per holder

## Usage Guide

### Creating an Account

```clarity
(contract-call? .growth-ledger create-account 
  "Emergency Fund"      ;; account name
  u100000000            ;; milestone target (100 STX)
  u5000000              ;; deposit amount (5 STX)
  u144                  ;; frequency (approx. 1 day in blocks)
  true                  ;; compound interest enabled
)
```

### Making Deposits

```clarity
(contract-call? .growth-ledger deposit-funds u5000000) ;; Deposit 5 STX
```

### Checking Progress

```clarity
(contract-call? .growth-ledger calculate-milestone-progress tx-sender)
;; Returns: { progress-percentage: uint, remaining-amount: uint }
```

### Withdrawing Funds

```clarity
(contract-call? .growth-ledger withdraw-balance u10000000) ;; Withdraw 10 STX
;; Note: Subject to withdrawal fee (default 1%)
```

### Updating Goals

```clarity
(contract-call? .growth-ledger update-milestone-target u150000000) ;; New target: 150 STX
```

## Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-account-details` | Retrieve complete account information |
| `get-holder-statistics` | View lifetime deposit/withdrawal stats |
| `get-activity-record` | Fetch specific transaction log entry |
| `calculate-milestone-progress` | Get current progress toward goal |
| `get-withdrawal-fee` | Query current withdrawal fee percentage |
| `get-activity-count` | Get total number of logged activities |

## Administrative Functions

### Award Rewards
```clarity
(contract-call? .growth-ledger award-reward-credit 
  'SP1234...ABCD        ;; beneficiary
  u2000000              ;; reward amount (2 STX)
)
```

### Adjust Withdrawal Fee
```clarity
(contract-call? .growth-ledger adjust-withdrawal-fee u200) ;; Set to 2% (200 basis points)
;; Maximum allowed: 10% (1000 basis points)
```

## Security Features

- **Access Control**: Administrative functions restricted to contract deployer
- **Input Validation**: All parameters checked for valid ranges and values
- **State Verification**: Account existence and status validated before operations
- **Balance Protection**: Prevents overdraft attempts with insufficient funds checks
- **Fee Limitations**: Withdrawal fees capped at 10% maximum

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-admin-only` | Operation requires admin privileges |
| u101 | `err-account-not-found` | Account does not exist for this principal |
| u102 | `err-account-exists` | Account already exists for this principal |
| u103 | `err-insufficient-funds` | Insufficient balance for withdrawal |
| u104 | `err-invalid-input` | Invalid parameter value provided |
| u105 | `err-account-locked` | Account is currently inactive/locked |
| u106 | `err-unauthorized-action` | Caller not authorized for this action |

## Best Practices

1. **Set Realistic Milestones**: Choose achievable targets to maintain motivation
2. **Regular Deposits**: Consistent contributions maximize compound benefits
3. **Monitor Progress**: Use read-only functions to track advancement
4. **Plan Withdrawals**: Consider the withdrawal fee when planning fund access
5. **Secure Your Keys**: Maintain control of your principal for account management

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin layer)
- **Language**: Clarity
- **Token**: STX (Stacks native token)
- **Fee Basis**: Basis points (1% = 100 basis points)
- **Block Time**: ~10 minutes average (Bitcoin anchored)
