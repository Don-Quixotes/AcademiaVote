# AcademiaVote

A DAO-native governance protocol for university governance and student organization decisions, built on the Stacks blockchain using Clarity smart contracts. AcademiaVote features role-based voting with weighted influence and multi-tiered approval workflows designed for academic institutional hierarchies.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Considerations](#security-considerations)
- [License](#license)

## Overview

AcademiaVote addresses the unique governance needs of academic institutions by providing a transparent, immutable, and hierarchical decision-making framework. The protocol supports:

- Student organizations seeking democratic governance
- Department-level academic decisions
- Faculty and college-wide policy proposals
- University-wide institutional changes

The multi-tiered approval system ensures that proposals requiring broader institutional impact receive appropriate oversight from relevant stakeholders at each organizational level.

## Features

### Role-Based Voting System

Five distinct roles with weighted voting influence:

| Role | Weight | Description |
|------|--------|-------------|
| Student | 1x | Standard voting weight for enrolled students |
| Faculty | 2x | Enhanced weight for teaching staff |
| Department Head | 3x | Leadership weight for department administrators |
| Dean | 4x | Executive weight for college/faculty deans |
| Admin | 5x | Maximum weight for university administrators |

### Multi-Tiered Approval Workflow

Proposals are categorized into four tiers based on organizational scope:

1. **Student Organization (Tier 1)**: Requires faculty-level approval
2. **Department (Tier 2)**: Requires department head approval after Tier 1
3. **Faculty/College (Tier 3)**: Requires dean approval after Tiers 1-2
4. **University (Tier 4)**: Requires admin approval after all previous tiers

### Governance Features

- **Quorum Requirements**: 20% minimum participation required for valid votes
- **Voting Period**: Approximately 10 days (1,440 blocks at ~10 min/block)
- **Sequential Approval**: Higher tiers require all lower tiers to be approved first
- **Member Management**: Complete lifecycle management for institutional members
- **Vote Tracking**: Immutable record of all votes with weight attribution

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Contract Version | 1.0.0 |
| Voting Period | 1,440 blocks (~10 days) |
| Minimum Quorum | 20% |
| Maximum Title Length | 100 characters (ASCII) |
| Maximum Description Length | 500 characters (ASCII) |
| Department Name Length | 50 characters (ASCII) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-MEMBER | Member already registered |
| u102 | ERR-NOT-MEMBER | Caller is not an active member |
| u103 | ERR-INVALID-ROLE | Role value out of valid range |
| u104 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u105 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u106 | ERR-ALREADY-VOTED | Member has already voted on proposal |
| u107 | ERR-VOTING-CLOSED | Proposal voting is not active |
| u108 | ERR-PROPOSAL-NOT-APPROVED | Proposal has not passed voting |
| u109 | ERR-ALREADY-EXECUTED | Proposal has already been executed |
| u110 | ERR-QUORUM-NOT-MET | Minimum participation not reached |
| u111 | ERR-INVALID-TIER | Tier value out of valid range |
| u112 | ERR-TIER-NOT-APPROVED | Required previous tier not approved |
| u113 | ERR-INVALID-TITLE | Title is empty or invalid |
| u114 | ERR-INVALID-DESCRIPTION | Description is empty or invalid |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16.0.0 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/AcademiaVote.git
cd AcademiaVote
```

2. Install dependencies:

```bash
cd AcademiaVote_contract
npm install
```

3. Verify the installation:

```bash
clarinet check
```

4. Run tests:

```bash
clarinet test
```

Or using vitest:

```bash
npm test
```

## Usage

### Member Registration

Before participating in governance, members must be registered by an administrator:

```clarity
;; Register a student in the Computer Science department
(contract-call? .AcademiaVote register-member
    'SP2J6Y09JMFWWZCT4VJR9D0VD4QXNXBVJ9K8S7G2D
    u1
    "Computer Science")

;; Register a faculty member
(contract-call? .AcademiaVote register-member
    'SP3K8BC0PPEVCV7NZ6QSRWPQ2JE9E5B6N3PA0KR96
    u2
    "Mathematics")

;; Register a department head
(contract-call? .AcademiaVote register-member
    'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR
    u3
    "Physics")
```

### Creating Proposals

Active members can create proposals at their appropriate tier:

```clarity
;; Create a student organization level proposal
(contract-call? .AcademiaVote create-proposal
    "Increase Club Funding"
    "Proposal to increase annual budget allocation for registered student clubs by 15% to support expanded programming and outreach activities."
    u1)

;; Create a department level proposal
(contract-call? .AcademiaVote create-proposal
    "New Course Curriculum"
    "Introduce a new interdisciplinary course combining data science and environmental studies for the upcoming academic year."
    u2)

;; Create a university-wide proposal
(contract-call? .AcademiaVote create-proposal
    "Campus Sustainability Initiative"
    "Implement comprehensive sustainability measures including solar panel installation, waste reduction programs, and green transportation incentives."
    u4)
```

### Voting on Proposals

Members cast votes with their role-weighted influence:

```clarity
;; Vote in favor of proposal #1
(contract-call? .AcademiaVote vote u1 true)

;; Vote against proposal #2
(contract-call? .AcademiaVote vote u2 false)
```

### Finalizing and Executing Proposals

After the voting period ends:

```clarity
;; Finalize voting (can be called by anyone after voting period)
(contract-call? .AcademiaVote finalize-proposal u1)

;; Approve at each required tier (by authorized members)
(contract-call? .AcademiaVote approve-tier u1 u1)  ;; Student org tier
(contract-call? .AcademiaVote approve-tier u1 u2)  ;; Department tier

;; Execute the proposal after all approvals
(contract-call? .AcademiaVote execute-proposal u1)
```

### Querying Contract State

```clarity
;; Get member information
(contract-call? .AcademiaVote get-member 'SP2J6Y09JMFWWZCT4VJR9D0VD4QXNXBVJ9K8S7G2D)

;; Get proposal details
(contract-call? .AcademiaVote get-proposal u1)

;; Check if voting is still active
(contract-call? .AcademiaVote is-voting-active u1)

;; Get a member's voting weight
(contract-call? .AcademiaVote get-member-voting-weight 'SP2J6Y09JMFWWZCT4VJR9D0VD4QXNXBVJ9K8S7G2D)

;; Check if proposal has all required approvals
(contract-call? .AcademiaVote is-proposal-fully-approved u1)
```

## Contract Functions

### Membership Functions (Admin Only)

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-member` | `new-member: principal, role: uint, department: string-ascii` | Register a new member with specified role and department |
| `update-member-role` | `member: principal, new-role: uint` | Update an existing member's role |
| `deactivate-member` | `member: principal` | Deactivate a member (removes from active count) |

### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii, description: string-ascii, tier: uint` | Create a new proposal (active members only) |
| `vote` | `proposal-id: uint, vote-for: bool` | Cast a weighted vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Close voting and determine outcome (after voting period) |
| `approve-tier` | `proposal-id: uint, tier: uint` | Approve a passed proposal at a specific tier |
| `execute-proposal` | `proposal-id: uint` | Execute a fully approved proposal |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-member` | `member: principal` | Member details (role, department, status, join date) |
| `get-proposal` | `proposal-id: uint` | Complete proposal information |
| `get-vote` | `proposal-id: uint, voter: principal` | Vote details (direction and weight) |
| `get-tier-approval` | `proposal-id: uint, tier: uint` | Tier approval status and approver |
| `get-proposal-count` | none | Total number of proposals created |
| `get-member-count` | none | Total number of active members |
| `is-voting-active` | `proposal-id: uint` | Boolean indicating if voting is open |
| `get-member-voting-weight` | `member: principal` | Voting weight for specified member |
| `is-proposal-fully-approved` | `proposal-id: uint` | Boolean indicating all tiers approved |
| `get-role-name` | `role: uint` | Human-readable role name |
| `get-tier-name` | `tier: uint` | Human-readable tier name |

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:

```bash
cd AcademiaVote_contract
clarinet console
```

2. Deploy contracts automatically in the console environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or create a testnet configuration.

2. Ensure you have testnet STX for deployment fees.

3. Deploy using Clarinet:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Create a mainnet deployment plan:

```bash
clarinet deployments generate --mainnet
```

2. Review the generated deployment plan carefully.

3. Apply the deployment:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Register initial administrators
2. Set up department structures
3. Register founding members with appropriate roles
4. Communicate contract address to stakeholders

## Security Considerations

### Access Control

- Only the contract owner and designated admins can register members
- Role changes require admin authorization
- Tier approvals require role-appropriate authorization levels
- Sequential tier approval prevents bypassing lower-level oversight

### Voting Integrity

- Each member can only vote once per proposal
- Votes cannot be changed after submission
- Voting weights are determined by role at time of vote
- Quorum requirements prevent low-participation decisions

### Proposal Lifecycle

- Proposals cannot be modified after creation
- Voting periods are enforced by block height
- Finalization requires quorum to be met
- Execution requires all tier approvals

### Recommendations

1. **Key Management**: Secure admin private keys using hardware wallets or multi-signature schemes
2. **Role Assignment**: Implement off-chain verification processes before assigning elevated roles
3. **Monitoring**: Set up event monitoring for critical contract interactions
4. **Gradual Rollout**: Start with lower-tier proposals to test governance processes
5. **Documentation**: Maintain off-chain records of proposal intents and outcomes
6. **Audit**: Consider professional security audit before mainnet deployment with significant value

### Known Limitations

- Title and description lengths are constrained by Clarity string limits
- Department names must use ASCII characters only
- No built-in delegation mechanism for voting
- Proposal execution is symbolic (does not trigger external contract calls)

## Project Structure

```
AcademiaVote/
├── AcademiaVote_contract/
│   ├── contracts/
│   │   └── AcademiaVote.clar    # Main smart contract
│   ├── tests/                    # Test files
│   ├── settings/                 # Deployment configurations
│   ├── Clarinet.toml            # Clarinet configuration
│   ├── package.json             # Node.js dependencies
│   ├── tsconfig.json            # TypeScript configuration
│   └── vitest.config.js         # Test runner configuration
├── README.md                     # This file
└── .gitignore                   # Git ignore rules
```

## License

This project is open source. Please refer to the LICENSE file for details.

---

Built with Clarity on the Stacks blockchain.
