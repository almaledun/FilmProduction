# FilmProduction

A multi-signature wallet smart contract for movie financing requiring approval from producer, director, and investor.

## Overview

FilmProduction is a Clarity smart contract built on the Stacks blockchain that enables secure management of film production funds through a multi-signature approval mechanism. The contract requires consensus from three key stakeholders (producer, director, and investor) before any funds can be disbursed, ensuring transparent and democratic financial management for movie projects.

## Features

- **Multi-Signature Authorization**: Requires approval from all three roles (producer, director, investor) to execute any payment
- **Role-Based Access Control**: Three distinct roles with specific permissions and responsibilities
- **Proposal System**: Create spending proposals with recipient, amount, and description
- **Secure Fund Management**: Deposit tracking and balance management with STX transfers
- **Signature Tracking**: Monitor approval status for each proposal from each stakeholder
- **Execution Control**: Automated execution of proposals once all required signatures are collected
- **Transparency**: All proposals, signatures, and transactions are recorded on-chain
- **Deposit History**: Track individual contributions from all participants

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Name**: FilmProduction

### Architecture

The contract implements a three-party multi-signature wallet with the following components:

- **Data Variables**: Store producer, director, investor principals, initialization status, proposal counter, and contract balance
- **Data Maps**: Track proposals and individual deposits
- **Authorization System**: Role-based access control for all sensitive operations
- **Proposal Lifecycle**: Creation, signing, and execution phases

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Node.js and npm (for package management)
- Stacks wallet for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd FilmProduction
```

2. Navigate to the contract directory:
```bash
cd FilmProduction_contract
```

3. Install dependencies (if any):
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

The contract must be initialized before use. Only the initial deployer can call this function.

```clarity
(contract-call? .FilmProduction initialize
    'ST1PRODUCER...
    'ST1DIRECTOR...
    'ST1INVESTOR...)
```

### Deposit Funds

Any party can deposit STX into the contract:

```clarity
(contract-call? .FilmProduction deposit u1000000)
```

### Create a Spending Proposal

Authorized parties (producer, director, or investor) can create proposals:

```clarity
(contract-call? .FilmProduction create-proposal
    'ST1RECIPIENT...
    u500000
    "Payment for camera equipment")
```

### Sign a Proposal

Each authorized party must sign the proposal:

```clarity
;; Producer signs
(contract-call? .FilmProduction sign-proposal u1)

;; Director signs
(contract-call? .FilmProduction sign-proposal u1)

;; Investor signs
(contract-call? .FilmProduction sign-proposal u1)
```

### Execute a Proposal

Once all three signatures are collected, any authorized party can execute:

```clarity
(contract-call? .FilmProduction execute-proposal u1)
```

### Query Contract State

Read-only functions to query contract data:

```clarity
;; Get contract balance
(contract-call? .FilmProduction get-balance)

;; Get proposal details
(contract-call? .FilmProduction get-proposal u1)

;; Get signature count
(contract-call? .FilmProduction get-signatures u1)

;; Check roles
(contract-call? .FilmProduction get-producer)
(contract-call? .FilmProduction get-director)
(contract-call? .FilmProduction get-investor)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
```clarity
(initialize (new-producer principal) (new-director principal) (new-investor principal))
```
Initializes the contract with the three authorized roles. Can only be called once by the deployer.

**Parameters:**
- `new-producer`: Principal address of the producer
- `new-director`: Principal address of the director
- `new-investor`: Principal address of the investor

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-ALREADY-INITIALIZED (u101)`: Contract already initialized
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not authorized

#### `deposit`
```clarity
(deposit (amount uint))
```
Deposits STX into the contract. Available after initialization.

**Parameters:**
- `amount`: Amount of STX to deposit (in microSTX)

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-INITIALIZED (u102)`: Contract not initialized
- `ERR-INVALID-AMOUNT (u103)`: Amount must be greater than 0

#### `create-proposal`
```clarity
(create-proposal (recipient principal) (amount uint) (description (string-ascii 256)))
```
Creates a new spending proposal. Only authorized parties can create proposals. The creator automatically signs the proposal.

**Parameters:**
- `recipient`: Principal address to receive funds
- `amount`: Amount to transfer (in microSTX)
- `description`: Description of the proposal (max 256 characters)

**Returns:** `(ok proposal-id)` - The ID of the created proposal

**Errors:**
- `ERR-NOT-INITIALIZED (u102)`: Contract not initialized
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not authorized
- `ERR-INVALID-AMOUNT (u103)`: Amount must be greater than 0
- `ERR-INSUFFICIENT-BALANCE (u109)`: Insufficient contract balance

#### `sign-proposal`
```clarity
(sign-proposal (proposal-id uint))
```
Signs an existing proposal. Each role can sign once per proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to sign

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-INITIALIZED (u102)`: Contract not initialized
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not authorized
- `ERR-PROPOSAL-NOT-FOUND (u105)`: Proposal does not exist
- `ERR-PROPOSAL-EXECUTED (u107)`: Proposal already executed
- `ERR-ALREADY-SIGNED (u104)`: Caller already signed this proposal
- `ERR-INVALID-ROLE (u110)`: Caller does not have a valid role

#### `execute-proposal`
```clarity
(execute-proposal (proposal-id uint))
```
Executes a proposal that has all three required signatures. Transfers funds to the recipient.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-INITIALIZED (u102)`: Contract not initialized
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not authorized
- `ERR-PROPOSAL-NOT-FOUND (u105)`: Proposal does not exist
- `ERR-PROPOSAL-EXECUTED (u107)`: Proposal already executed
- `ERR-INSUFFICIENT-SIGNATURES (u108)`: Not all signatures collected
- `ERR-INSUFFICIENT-BALANCE (u109)`: Insufficient contract balance

### Read-Only Functions

#### `get-producer`
Returns the producer's principal address.

#### `get-director`
Returns the director's principal address.

#### `get-investor`
Returns the investor's principal address.

#### `get-balance`
Returns the current contract balance in microSTX.

#### `get-proposal`
```clarity
(get-proposal (proposal-id uint))
```
Returns the details of a specific proposal including recipient, amount, description, signatures, and execution status.

#### `get-proposal-count`
Returns the total number of proposals created.

#### `get-deposit`
```clarity
(get-deposit (depositor principal))
```
Returns the total amount deposited by a specific principal.

#### `is-initialized`
Returns whether the contract has been initialized.

#### `get-signatures`
```clarity
(get-signatures (proposal-id uint))
```
Returns the number of signatures (0-3) collected for a proposal.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized for this operation |
| u101 | ERR-ALREADY-INITIALIZED | Contract has already been initialized |
| u102 | ERR-NOT-INITIALIZED | Contract has not been initialized |
| u103 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u104 | ERR-ALREADY-SIGNED | Signer has already signed this proposal |
| u105 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u106 | ERR-PROPOSAL-EXPIRED | Proposal has expired (not currently implemented) |
| u107 | ERR-PROPOSAL-EXECUTED | Proposal has already been executed |
| u108 | ERR-INSUFFICIENT-SIGNATURES | Not all required signatures present |
| u109 | ERR-INSUFFICIENT-BALANCE | Contract balance too low for operation |
| u110 | ERR-INVALID-ROLE | Caller does not have a valid role |

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
(contract-call? .FilmProduction initialize tx-sender tx-sender tx-sender)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Initialize the contract with the correct producer, director, and investor addresses

5. Test with small deposits before committing significant funds

## Security Notes

### Best Practices

- **Initialization**: Ensure correct principal addresses are used during initialization. This operation cannot be reversed.
- **Address Verification**: Always verify recipient addresses in proposals before signing.
- **Balance Checks**: Monitor contract balance regularly to ensure sufficient funds for operations.
- **Signature Collection**: All three signatures are mandatory for execution - no shortcuts or workarounds exist.
- **Role Management**: The three roles (producer, director, investor) are immutable after initialization.

### Known Limitations

- **No Role Transfer**: Once initialized, role assignments cannot be changed. Choose addresses carefully.
- **No Proposal Cancellation**: Proposals cannot be cancelled once created, only left unsigned.
- **No Expiration Enforcement**: While ERR-PROPOSAL-EXPIRED exists, expiration logic is not currently implemented.
- **No Withdrawal Function**: Deposited funds can only be disbursed through the proposal system - there is no emergency withdrawal.

### Security Considerations

- **Immutable Roles**: The producer, director, and investor addresses are set permanently at initialization. Ensure these are secure, controlled addresses.
- **Multi-Sig Required**: The requirement for all three signatures prevents unilateral fund access, but also means funds are locked if any party loses access.
- **No Partial Signatures**: A proposal cannot be executed with only 1 or 2 signatures - all 3 are mandatory.
- **Front-Running**: Proposal creation and signing are separate transactions, which could be subject to front-running on public chains.
- **Balance Tracking**: The contract maintains its own balance variable, which must stay synchronized with actual STX holdings.

### Audit Recommendations

Before mainnet deployment:
1. Conduct a professional security audit
2. Test all functions thoroughly on testnet
3. Verify error handling and edge cases
4. Test with multiple users in different scenarios
5. Ensure proper key management for all three roles

## License

[Add your license information here]

## Contributing

[Add contribution guidelines here]

## Contact

[Add contact information here]
