# MusicRoyalties Smart Contract

## Overview

MusicRoyalties is a Clarity smart contract that implements a multi-signature wallet system for managing music royalty payments. The contract requires approval from both an artist and a record label before funds can be withdrawn, ensuring transparent and secure distribution of royalties.

## Features

- **Multi-signature authorization**: Requires approval from both artist and label for withdrawals
- **Proposal-based withdrawals**: Any authorized party can create withdrawal proposals
- **Automatic creator approval**: The party creating a proposal automatically approves it
- **Secure fund management**: STX tokens are held in the contract and can only be withdrawn with proper authorization
- **Transparent proposal tracking**: All proposals are stored on-chain with full details

## Contract Initialization

The contract must be initialized before use:
```clarity
(contract-call? .music-royalties initialize artist-principal label-principal)
```

Only the contract deployer can initialize the contract, and it can only be initialized once.

## Core Functions

### Deposit Royalties

Anyone can deposit STX into the contract:
```clarity
(contract-call? .music-royalties deposit amount)
```

### Create Withdrawal Proposal

Either the artist or label can create a withdrawal proposal:
```clarity
(contract-call? .music-royalties create-proposal recipient-principal amount)
```

The creator automatically approves the proposal upon creation. Returns the proposal ID.

### Approve Proposal

The other party must approve the proposal:
```clarity
(contract-call? .music-royalties approve-proposal proposal-id)
```

### Execute Proposal

Once both parties have approved, anyone can execute the proposal:
```clarity
(contract-call? .music-royalties execute-proposal proposal-id)
```

The funds will be transferred to the specified recipient, and the proposal will be marked as executed.

## Read-Only Functions

### Get Contract Balance
```clarity
(contract-call? .music-royalties get-balance)
```

### Get Artist Principal
```clarity
(contract-call? .music-royalties get-artist)
```

### Get Label Principal
```clarity
(contract-call? .music-royalties get-label)
```

### Get Proposal Details
```clarity
(contract-call? .music-royalties get-proposal proposal-id)
```

Returns a proposal object with the following fields:
- `recipient`: The receiving principal
- `amount`: The withdrawal amount in microSTX
- `artist-approved`: Boolean indicating artist approval
- `label-approved`: Boolean indicating label approval
- `executed`: Boolean indicating if the proposal has been executed
- `created-by`: The principal that created the proposal
- `created-at`: The block height when the proposal was created

### Get Proposal Nonce
```clarity
(contract-call? .music-royalties get-proposal-nonce)
```

Returns the next proposal ID that will be used.

### Check Initialization Status
```clarity
(contract-call? .music-royalties is-initialized)
```

### Check Proposal Approval Status
```clarity
(contract-call? .music-royalties is-proposal-approved proposal-id)
```

Returns `true` if both artist and label have approved the proposal.

## Error Codes

- `u100`: Not authorized to perform this action
- `u101`: Contract already initialized
- `u102`: Contract not initialized
- `u103`: Invalid amount (must be greater than 0)
- `u104`: Insufficient balance in contract
- `u105`: Proposal not found
- `u106`: Already approved by this party
- `u107`: Proposal already executed
- `u108`: Not enough approvals to execute
- `u109`: Transfer failed

## Usage Example

1. **Deploy and Initialize**:
```clarity
   (contract-call? .music-royalties initialize 'ST1ARTIST... 'ST1LABEL...)
```

2. **Deposit Royalties**:
```clarity
   (contract-call? .music-royalties deposit u1000000)
```

3. **Artist Creates Withdrawal Proposal**:
```clarity
   (contract-call? .music-royalties create-proposal 'ST1RECIPIENT... u500000)
   ;; Returns (ok u0) - proposal ID is 0
```

4. **Label Approves**:
```clarity
   (contract-call? .music-royalties approve-proposal u0)
```

5. **Execute Proposal**:
```clarity
   (contract-call? .music-royalties execute-proposal u0)
```

## Security Considerations

- The contract uses the `as-contract` context to hold funds securely
- Both parties must approve before any withdrawal can be executed
- Proposals cannot be modified after creation
- Each party can only approve once per proposal
- Executed proposals cannot be executed again
