# ZoningDAO

A decentralized autonomous organization for managing municipal zoning proposals with multi-stakeholder voting and approval workflows on the Stacks blockchain.

## Overview

ZoningDAO is a smart contract protocol that enables transparent, democratic management of municipal zoning decisions. The protocol allows registered stakeholders (residents, businesses, and municipal entities) to propose zoning changes, vote on proposals, and execute approved changes through a structured governance mechanism.

## Features

- **Stakeholder Registration**: Multi-type stakeholder system supporting residents, businesses, and municipal entities
- **Proposal Management**: Create and manage zoning proposals with detailed specifications including zone IDs and zoning types
- **Democratic Voting**: Decentralized voting mechanism with configurable voting periods
- **Threshold-Based Approval**: 60% approval threshold required for proposal passage
- **Proposal Lifecycle**: Complete workflow from proposal creation through voting, finalization, and execution
- **Vote Tracking**: Transparent vote recording preventing double-voting
- **Access Control**: Owner-only functions for critical operations like proposal execution and stakeholder removal
- **Read-Only Queries**: Public functions to query proposals, stakeholders, votes, and system statistics

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Contract Name**: ZoningDAO
- **Voting Threshold**: 60% approval required
- **Proposal Status Types**: active, approved, rejected, executed
- **Stakeholder Types**: resident, business, municipal

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ZoningDAO
```

2. Navigate to the contract directory:
```bash
cd ZoningDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract setup:
```bash
clarinet check
```

## Usage Examples

### Register as a Stakeholder

```clarity
(contract-call? .ZoningDAO register-stakeholder "resident")
```

Stakeholder types: `"resident"`, `"business"`, or `"municipal"`

### Create a Zoning Proposal

```clarity
(contract-call? .ZoningDAO create-proposal
    u"Rezoning Main Street"
    u"Proposal to change Main Street from residential to mixed-use zoning to support local businesses while maintaining residential character"
    "ZONE-001"
    "mixed-use"
    u144)  ;; voting period in blocks (approximately 1 day)
```

### Vote on a Proposal

```clarity
;; Vote for the proposal
(contract-call? .ZoningDAO vote-on-proposal u1 true)

;; Vote against the proposal
(contract-call? .ZoningDAO vote-on-proposal u1 false)
```

### Finalize a Proposal

```clarity
(contract-call? .ZoningDAO finalize-proposal u1)
```

### Execute an Approved Proposal (Owner Only)

```clarity
(contract-call? .ZoningDAO execute-proposal u1)
```

### Query Proposal Details

```clarity
(contract-call? .ZoningDAO get-proposal u1)
```

### Check Stakeholder Status

```clarity
(contract-call? .ZoningDAO get-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Get Vote Information

```clarity
(contract-call? .ZoningDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `register-stakeholder`
Registers the transaction sender as a stakeholder in the DAO.

**Parameters:**
- `stakeholder-type` (string-ascii 20): Type of stakeholder - "resident", "business", or "municipal"

**Returns:** `(response bool uint)`

**Errors:**
- `err-already-exists (u102)`: Address is already registered as a stakeholder

#### `create-proposal`
Creates a new zoning proposal. Only registered stakeholders can create proposals.

**Parameters:**
- `title` (string-utf8 100): Proposal title
- `description` (string-utf8 500): Detailed proposal description
- `zone-id` (string-ascii 50): Identifier for the zone being modified
- `proposed-zoning` (string-ascii 50): New zoning classification (e.g., "residential", "commercial", "industrial", "mixed-use")
- `voting-period` (uint): Duration of voting period in blocks

**Returns:** `(response uint uint)` - Returns the new proposal ID on success

**Errors:**
- `err-not-stakeholder (u108)`: Caller is not a registered stakeholder

#### `vote-on-proposal`
Allows registered stakeholders to vote on active proposals.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to vote on
- `vote-for` (bool): true to vote for, false to vote against

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found (u101)`: Proposal does not exist
- `err-not-stakeholder (u108)`: Caller is not a registered stakeholder
- `err-already-voted (u104)`: Caller has already voted on this proposal
- `err-proposal-closed (u105)`: Proposal voting period has ended or status is not active

#### `finalize-proposal`
Finalizes a proposal after the voting period ends, determining approval or rejection based on the voting threshold.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to finalize

**Returns:** `(response (string-ascii 8) uint)` - Returns "approved" or "rejected"

**Errors:**
- `err-not-found (u101)`: Proposal does not exist
- `err-proposal-active (u106)`: Voting period has not yet ended
- `err-proposal-closed (u105)`: Proposal has already been finalized

#### `execute-proposal`
Executes an approved proposal. Only the contract owner can execute proposals.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to execute

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-not-found (u101)`: Proposal does not exist
- `err-insufficient-approvals (u107)`: Proposal status is not "approved"
- `err-already-exists (u102)`: Proposal has already been executed

#### `remove-stakeholder`
Removes a stakeholder from the registry. Only the contract owner can remove stakeholders.

**Parameters:**
- `stakeholder` (principal): Address of the stakeholder to remove

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-not-found (u101)`: Stakeholder does not exist

### Read-Only Functions

#### `get-proposal`
Retrieves proposal details by ID.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(response (optional proposal-data) uint)`

#### `get-stakeholder`
Retrieves stakeholder information by principal.

**Parameters:**
- `stakeholder` (principal): Address of the stakeholder

**Returns:** `(response (optional stakeholder-data) uint)`

#### `get-vote`
Retrieves vote information for a specific proposal and voter.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `voter` (principal): Address of the voter

**Returns:** `(response (optional vote-data) uint)`

#### `is-stakeholder`
Checks if an address is a registered stakeholder.

**Parameters:**
- `address` (principal): Address to check

**Returns:** `bool`

#### `get-proposal-count`
Returns the total number of proposals created.

**Returns:** `(response uint uint)`

#### `get-stakeholder-count`
Returns the total number of registered stakeholders.

**Returns:** `(response uint uint)`

#### `get-voting-threshold`
Returns the voting threshold percentage (60).

**Returns:** `(response uint uint)`

#### `get-contract-owner`
Returns the contract owner's principal.

**Returns:** `(response principal uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on the Stacks Explorer

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test all functionality on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment and initialization

## Security Notes

### Access Control

- **Contract Owner Privileges**: The contract owner has exclusive rights to execute approved proposals and remove stakeholders. Ensure the owner principal is secured with a hardware wallet or multi-signature setup.

### Voting Integrity

- **Double Voting Prevention**: The contract prevents stakeholders from voting multiple times on the same proposal through the votes map.
- **Voting Period Enforcement**: Votes are only accepted during the active voting period, preventing manipulation after voting closes.

### Proposal Lifecycle

- **Status Validation**: Proposals can only transition through valid states (active → approved/rejected → executed), preventing unauthorized state changes.
- **Execution Control**: Only approved proposals can be executed, and only once, preventing replay attacks.

### Stakeholder Management

- **Registration Validation**: The contract prevents duplicate stakeholder registration.
- **Type Enforcement**: Stakeholder types are stored but not currently validated against a whitelist. Consider adding validation if strict type control is required.

### Best Practices

1. **Voting Period Configuration**: Choose appropriate voting periods based on block times (approximately 10 minutes per block on Stacks mainnet).

2. **Threshold Awareness**: The 60% approval threshold is hardcoded. Consider the implications for proposal success rates in your community.

3. **Owner Key Management**: Use cold storage or multi-signature wallets for the contract owner principal.

4. **Proposal Content**: While the contract accepts proposal titles and descriptions, ensure proper validation and sanitization at the application layer.

5. **Gas Costs**: Consider the cost of operations, especially for stakeholder registration and proposal creation, when designing user flows.

6. **Finalization**: Proposals must be explicitly finalized after the voting period ends. Consider implementing automated finalization or clear UI prompts.

### Known Limitations

- No mechanism to update the voting threshold after deployment
- Stakeholder removal decrements the counter but does not prevent re-registration
- No built-in dispute resolution mechanism
- Proposal execution does not automatically update external state (implementation-dependent)

### Audit Recommendations

Before production deployment, consider:
- Third-party smart contract audit
- Formal verification of critical functions
- Stress testing with high proposal and stakeholder volumes
- Economic analysis of voting incentives and potential attack vectors

## License

See LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions and support, please open an issue in the GitHub repository.
