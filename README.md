# TreasuryVote

A transparent voting smart contract for DAO treasury spending and investment allocation built on the Stacks blockchain using Clarity.

## Overview

TreasuryVote provides a comprehensive DAO treasury management system that enables decentralized governance through proposal-based voting, secure fund release escrows, and multi-signature guardian approvals. The contract ensures transparent and democratic control over treasury funds while maintaining security through a layered approval process.

## Features

### Proposal-Based Governance
- Create spending or investment proposals with detailed descriptions
- Time-limited voting periods (~1 day in blocks)
- Configurable quorum requirements (20% participation threshold)
- Majority approval threshold (51%) for proposal passage

### Multi-Signature Fund Release
- Escrow system for approved proposals
- Guardian-based multi-sig approval (minimum 2 signatures required)
- Configurable guardian limits (2-10 guardians)
- Secure fund release mechanism

### Member Management
- Weighted voting power system
- Member registration with custom voting power
- Membership tracking with join timestamps

### Treasury Operations
- Direct STX deposits to treasury
- Transparent balance tracking
- Protected fund releases through escrow

### Security Features
- Owner-controlled administrative functions
- Guardian multi-sig for fund releases
- Proposal cancellation capabilities
- Escrow cancellation by guardians

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Layer 2 Bitcoin blockchain |
| Language | Clarity | Decidable smart contract language |
| Voting Period | 144 blocks | Approximately 1 day |
| Quorum Percentage | 20% | Minimum participation required |
| Approval Threshold | 51% | Votes needed to pass |
| Max Guardians | 10 | Maximum guardian signers |
| Min Guardians | 2 | Minimum guardian signers |
| Required Signatures | 2 | Signatures needed for escrow release |

### Proposal Types
- `PROPOSAL-TYPE-SPENDING` (u1): General treasury spending
- `PROPOSAL-TYPE-INVESTMENT` (u2): Investment allocations

### Proposal Statuses
- `STATUS-ACTIVE` (u1): Open for voting
- `STATUS-PASSED` (u2): Approved by voters
- `STATUS-REJECTED` (u3): Did not meet approval threshold
- `STATUS-EXECUTED` (u4): Funds released
- `STATUS-CANCELLED` (u5): Cancelled by guardians

### Escrow Statuses
- `ESCROW-PENDING` (u1): Awaiting guardian signatures
- `ESCROW-APPROVED` (u2): Ready for fund release
- `ESCROW-RELEASED` (u3): Funds transferred
- `ESCROW-CANCELLED` (u4): Cancelled by guardian

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development toolkit
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/TreasuryVote.git
cd TreasuryVote
```

2. Install dependencies:
```bash
cd TreasuryVote_contract
npm install
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Run contract checks:
```bash
clarinet check
```

## Usage Examples

### Initialize the Contract
After deployment, the contract owner must initialize the contract:
```clarity
(contract-call? .TreasuryVote initialize)
```

### Deposit Funds to Treasury
Any user can deposit STX to the treasury:
```clarity
(contract-call? .TreasuryVote deposit u1000000) ;; Deposit 1 STX (1,000,000 microSTX)
```

### Add a Member
Contract owner adds members with voting power:
```clarity
(contract-call? .TreasuryVote add-member 'ST1MEMBER... u1)
```

### Add a Guardian
Contract owner adds guardians for multi-sig:
```clarity
(contract-call? .TreasuryVote add-guardian 'ST1GUARDIAN...)
```

### Create a Proposal
Members can create spending or investment proposals:
```clarity
(contract-call? .TreasuryVote create-proposal
    "Marketing Budget Q1"
    "Allocate funds for Q1 marketing campaign including social media and events"
    u1  ;; PROPOSAL-TYPE-SPENDING
    u500000000  ;; Amount in microSTX (500 STX)
    'ST1RECIPIENT...
)
```

### Vote on a Proposal
Members cast votes on active proposals:
```clarity
;; Vote in favor
(contract-call? .TreasuryVote vote u1 true)

;; Vote against
(contract-call? .TreasuryVote vote u1 false)
```

### Finalize a Proposal
After the voting period ends, anyone can finalize:
```clarity
(contract-call? .TreasuryVote finalize-proposal u1)
```

### Guardian Signs Escrow
Guardians approve fund releases by signing:
```clarity
(contract-call? .TreasuryVote sign-escrow u1)
```

### Release Funds
After required signatures, release the escrow:
```clarity
(contract-call? .TreasuryVote release-escrow u1)
```

## Contract Functions Documentation

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `initialize` | Owner | Initialize contract, set up first guardian and member |
| `add-member` | Owner | Add new DAO member with voting power |
| `add-guardian` | Owner | Add new guardian for multi-sig |
| `remove-guardian` | Owner | Deactivate a guardian |
| `transfer-ownership` | Owner | Transfer contract ownership |

### Treasury Functions

| Function | Access | Description |
|----------|--------|-------------|
| `deposit` | Public | Deposit STX to treasury |
| `release-escrow` | Public | Release approved escrow funds |

### Governance Functions

| Function | Access | Description |
|----------|--------|-------------|
| `create-proposal` | Member | Create new spending/investment proposal |
| `vote` | Member | Cast vote on active proposal |
| `finalize-proposal` | Public | Finalize proposal after voting period |

### Escrow Functions

| Function | Access | Description |
|----------|--------|-------------|
| `sign-escrow` | Guardian | Sign escrow for multi-sig approval |
| `cancel-escrow` | Guardian | Cancel pending or approved escrow |

### Read-Only Functions

| Function | Returns |
|----------|---------|
| `get-treasury-balance` | Current treasury balance |
| `get-proposal` | Proposal details by ID |
| `get-escrow` | Escrow details by ID |
| `get-vote` | Vote record for proposal/voter |
| `get-member` | Member details |
| `get-guardian` | Guardian details |
| `get-escrow-signature` | Check if guardian signed escrow |
| `get-proposal-count` | Total proposals created |
| `get-escrow-count` | Total escrows created |
| `get-guardian-count` | Active guardian count |
| `get-total-members` | Total member count |
| `check-is-member` | Verify membership status |
| `check-is-guardian` | Verify guardian status |
| `get-contract-owner` | Current contract owner |
| `get-governance-params` | All governance parameters |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission |
| u101 | ERR-PROPOSAL-NOT-FOUND | Invalid proposal ID |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period ended |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal not in active state |
| u104 | ERR-ALREADY-VOTED | Duplicate vote attempt |
| u105 | ERR-INVALID-AMOUNT | Zero or invalid amount |
| u106 | ERR-INSUFFICIENT-TREASURY | Not enough funds |
| u107 | ERR-ESCROW-NOT-FOUND | Invalid escrow ID |
| u108 | ERR-ESCROW-NOT-APPROVED | Escrow lacks required signatures |
| u109 | ERR-GUARDIAN-EXISTS | Guardian already registered |
| u110 | ERR-NOT-GUARDIAN | Caller is not a guardian |
| u111 | ERR-ALREADY-SIGNED | Guardian already signed |
| u112 | ERR-QUORUM-NOT-MET | Insufficient voter participation |
| u113 | ERR-VOTING-PERIOD-ACTIVE | Cannot finalize during voting |
| u114 | ERR-ESCROW-ALREADY-RELEASED | Escrow funds already sent |
| u115 | ERR-ESCROW-ALREADY-CANCELLED | Escrow already cancelled |
| u116 | ERR-INVALID-PROPOSAL-TYPE | Must be spending or investment |
| u117 | ERR-MAX-GUARDIANS-REACHED | Guardian limit exceeded |
| u118 | ERR-MIN-GUARDIANS-REQUIRED | Cannot remove below minimum |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
cd TreasuryVote_contract
clarinet console
```

2. Deploy and test in the console environment.

### Testnet Deployment

1. Configure your testnet account in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure mainnet settings in `settings/Mainnet.toml`
3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully
5. Apply deployment:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. Call `initialize` to set up the contract
2. Add initial guardians (minimum 2 required)
3. Add initial DAO members
4. Deposit initial treasury funds

## Testing

Run the test suite:
```bash
cd TreasuryVote_contract
npm test
```

Run tests with coverage:
```bash
npm run test:coverage
```

## Project Structure

```
TreasuryVote/
├── README.md
├── .gitignore
└── TreasuryVote_contract/
    ├── Clarinet.toml           # Clarinet configuration
    ├── contracts/
    │   └── TreasuryVote.clar   # Main contract
    ├── tests/                   # Test files
    ├── settings/                # Network configurations
    ├── package.json
    ├── tsconfig.json
    └── vitest.config.js
```

## Security Notes

### Access Control
- Only the contract owner can add/remove members and guardians
- Only DAO members can create proposals and vote
- Only guardians can sign escrows and cancel pending releases
- Fund releases require minimum 2 guardian signatures

### Best Practices
- Always maintain at least 2 active guardians
- Review all proposals thoroughly before voting
- Monitor treasury balance before creating large proposals
- Use testnet extensively before mainnet deployment

### Audit Recommendations
- Conduct professional security audit before mainnet deployment
- Test all edge cases including:
  - Quorum boundary conditions
  - Guardian removal at minimum threshold
  - Concurrent proposal voting
  - Escrow signature race conditions

### Known Considerations
- Voting power is fixed at member creation time
- Guardian removal is soft-delete (sets inactive flag)
- Escrow cancellation is a single-guardian operation
- Block times may vary; voting period is block-based, not time-based

## License

This project is licensed under the MIT License. See the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## Support

For questions and support, please open an issue in the GitHub repository.
