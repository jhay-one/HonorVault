# HonorVault

Merit-based voting contract for industry honors and professional achievement recognition featuring nomination pools and community winner selection.

## Overview

HonorVault is a decentralized smart contract built on the Stacks blockchain using the Clarity programming language. It provides a transparent and immutable platform for creating nomination pools, submitting nominees for professional achievements, and enabling community-driven winner selection through fair voting mechanisms.

## Features

- **Nomination Pool Management**: Create customizable nomination pools with defined timeframes for nominations and voting phases
- **Merit-Based Nominations**: Nominate professionals for industry honors with detailed achievement descriptions
- **Community Voting**: Democratic voting system where each participant gets one vote per pool
- **Transparent Winner Selection**: Automated winner determination based on vote counts
- **Anti-Gaming Protections**: Prevention of self-nomination and double voting
- **Phase-Based Workflow**: Distinct nomination and voting phases with block-height timing
- **Participation Tracking**: Track user nominations and pool creation history
- **Category Organization**: Organize pools by industry categories

## Technical Specifications

| Specification | Details |
|---------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Max Pool Name Length | 64 characters |
| Max Description Length | 256 characters |
| Max Category Length | 32 characters |
| Max Nominees Per Pool | 20 (for winner calculation) |
| Max Pools Per Creator | 50 |
| Max Nominations Per User | 50 |

### Pool Status Constants

| Status | Value | Description |
|--------|-------|-------------|
| ACTIVE | u1 | Pool is in nomination or pre-voting phase |
| VOTING | u2 | Voting is currently active |
| COMPLETED | u3 | Winner has been selected |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR_NOT_AUTHORIZED | u100 | Caller lacks permission |
| ERR_POOL_NOT_FOUND | u101 | Pool ID does not exist |
| ERR_POOL_ALREADY_EXISTS | u102 | Pool already exists |
| ERR_NOMINEE_NOT_FOUND | u103 | Nominee not in pool |
| ERR_NOMINEE_ALREADY_EXISTS | u104 | Nominee already registered |
| ERR_ALREADY_VOTED | u105 | User has already voted |
| ERR_POOL_NOT_ACTIVE | u106 | Pool is not in active phase |
| ERR_POOL_STILL_ACTIVE | u107 | Pool voting has not ended |
| ERR_INVALID_POOL_PARAMS | u108 | Invalid pool parameters |
| ERR_VOTING_ENDED | u109 | Voting period has ended |
| ERR_VOTING_NOT_STARTED | u110 | Voting has not started |
| ERR_WINNER_ALREADY_SELECTED | u111 | Winner already determined |
| ERR_NO_NOMINEES | u112 | Pool has no nominees |
| ERR_SELF_NOMINATION_NOT_ALLOWED | u113 | Cannot nominate yourself |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/HonorVault.git
cd HonorVault
```

2. Install dependencies:
```bash
cd HonorVault_contract
npm install
```

3. Verify the contract compiles:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Nomination Pool

```clarity
;; Create a pool for "Developer of the Year" award
;; nomination-start: block 1000
;; nomination-end: block 2000
;; voting-start: block 2001
;; voting-end: block 3000
(contract-call? .HonorVault create-pool
    "Developer of the Year"
    "Recognizing outstanding contributions to open source development"
    "Technology"
    u1000
    u2000
    u2001
    u3000
)
;; Returns: (ok u1) - the new pool ID
```

### Nominating a Professional

```clarity
;; Nominate a developer for the award
(contract-call? .HonorVault nominate
    u1  ;; pool-id
    'SP2J6Y09NNZV5X6MFMDNQZ6QHHZ9J5CPJJ8FWR0V3  ;; nominee address
    "Jane Developer"
    "Created revolutionary blockchain development tools used by thousands"
)
;; Returns: (ok true)
```

### Casting a Vote

```clarity
;; Vote for a nominee (during voting phase)
(contract-call? .HonorVault vote
    u1  ;; pool-id
    'SP2J6Y09NNZV5X6MFMDNQZ6QHHZ9J5CPJJ8FWR0V3  ;; nominee address
)
;; Returns: (ok true)
```

### Selecting the Winner

```clarity
;; Select winner after voting ends (can be called by anyone)
(contract-call? .HonorVault select-winner u1)
;; Returns: (ok <winner-principal>)
```

### Querying Pool Information

```clarity
;; Get pool details
(contract-call? .HonorVault get-pool u1)

;; Check if pool is in nomination phase
(contract-call? .HonorVault is-pool-in-nomination-phase u1)

;; Check if pool is in voting phase
(contract-call? .HonorVault is-pool-in-voting-phase u1)

;; Get pool statistics
(contract-call? .HonorVault get-pool-stats u1)

;; Get the winner
(contract-call? .HonorVault get-pool-winner u1)
```

## Contract Functions Documentation

### Public Functions

#### create-pool
Creates a new nomination pool for professional achievement recognition.

```clarity
(create-pool
    (name (string-ascii 64))
    (description (string-ascii 256))
    (category (string-ascii 32))
    (nomination-start uint)
    (nomination-end uint)
    (voting-start uint)
    (voting-end uint)
) -> (response uint uint)
```

**Parameters:**
- `name`: Pool name (max 64 characters)
- `description`: Detailed description (max 256 characters)
- `category`: Industry category (max 32 characters)
- `nomination-start`: Block height when nominations begin
- `nomination-end`: Block height when nominations end
- `voting-start`: Block height when voting begins (must be >= nomination-end)
- `voting-end`: Block height when voting ends

**Returns:** Pool ID on success

---

#### nominate
Nominates a professional for recognition in a specific pool.

```clarity
(nominate
    (pool-id uint)
    (nominee principal)
    (nominee-name (string-ascii 64))
    (achievement (string-ascii 256))
) -> (response bool uint)
```

**Parameters:**
- `pool-id`: Target pool ID
- `nominee`: Principal address of the nominee
- `nominee-name`: Display name of the nominee
- `achievement`: Description of the achievement

**Constraints:**
- Must be during nomination phase
- Self-nomination is not allowed
- Each address can only be nominated once per pool

---

#### vote
Casts a vote for a nominee in a pool.

```clarity
(vote (pool-id uint) (nominee principal)) -> (response bool uint)
```

**Parameters:**
- `pool-id`: Target pool ID
- `nominee`: Principal address of the nominee to vote for

**Constraints:**
- Must be during voting phase
- Each voter can only vote once per pool

---

#### select-winner
Determines and records the winner based on vote counts.

```clarity
(select-winner (pool-id uint)) -> (response principal uint)
```

**Parameters:**
- `pool-id`: Target pool ID

**Constraints:**
- Can only be called after voting has ended
- Winner cannot be selected twice
- Pool must have at least one nominee

---

#### update-pool-status
Administrative function to update pool status.

```clarity
(update-pool-status (pool-id uint) (new-status uint)) -> (response bool uint)
```

**Parameters:**
- `pool-id`: Target pool ID
- `new-status`: New status value (1=ACTIVE, 2=VOTING, 3=COMPLETED)

**Access:** Pool creator or contract owner only

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-pool` | `pool-id: uint` | Pool data (optional) | Get complete pool details |
| `get-nominee` | `pool-id: uint, nominee: principal` | Nominee data (optional) | Get nominee information |
| `get-vote` | `pool-id: uint, voter: principal` | Vote record (optional) | Get voter's vote record |
| `has-voted` | `pool-id: uint, voter: principal` | `bool` | Check if user has voted |
| `get-pool-nominee-at` | `pool-id: uint, index: uint` | `principal` (optional) | Get nominee at index |
| `get-pool-count` | none | `uint` | Get total number of pools |
| `get-user-nominations` | `user: principal` | `list` | Get pools where user was nominated |
| `get-creator-pools` | `creator: principal` | `list` | Get pools created by user |
| `is-pool-in-nomination-phase` | `pool-id: uint` | `bool` | Check nomination phase status |
| `is-pool-in-voting-phase` | `pool-id: uint` | `bool` | Check voting phase status |
| `get-pool-winner` | `pool-id: uint` | `principal` (optional) | Get pool winner |
| `get-pool-stats` | `pool-id: uint` | Stats object (optional) | Get pool statistics |

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
cd HonorVault_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/)

## Project Structure

```
HonorVault/
├── HonorVault_contract/
│   ├── contracts/
│   │   └── HonorVault.clar      # Main smart contract
│   ├── tests/                    # Test files
│   ├── settings/                 # Deployment configurations
│   ├── Clarinet.toml            # Clarinet configuration
│   ├── package.json             # Node.js dependencies
│   ├── tsconfig.json            # TypeScript configuration
│   └── vitest.config.js         # Test runner configuration
└── README.md                     # This file
```

## Security Notes

### Access Control
- Pool status updates are restricted to pool creators and the contract owner
- Winner selection is permissionless but can only occur after voting ends

### Anti-Gaming Measures
- Self-nomination is explicitly prohibited
- Double voting prevention through voter record tracking
- One vote per address per pool

### Time-Based Security
- Block height is used for timing to prevent manipulation
- Nomination and voting phases are strictly enforced
- Phase transitions are validated before any state changes

### Limitations
- Winner calculation supports up to 20 nominees per pool due to fold iteration limits
- Users are limited to 50 pools created and 50 nominations received
- No mechanisms for vote delegation or weighted voting

### Recommendations
- Verify block heights carefully when creating pools
- Allow sufficient time between nomination-end and voting-start
- Consider the block time (~10 minutes) when planning phase durations
- Test thoroughly on testnet before mainnet deployment

## Testing

Run the test suite:

```bash
cd HonorVault_contract
npm test
```

Or using Clarinet directly:

```bash
clarinet test
```

## License

This project is open source. See the repository for license details.

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests: `clarinet test`
5. Submit a pull request
