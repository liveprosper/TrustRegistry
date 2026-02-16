# TrustRegistry

Cross-protocol trustworthiness oracle aggregating immutable credibility scores across all network interactions with weighted scoring and historical performance tracking.

## Overview

TrustRegistry is a Clarity smart contract built for the Stacks blockchain that serves as a decentralized reputation system. It aggregates trust scores from multiple protocols to create comprehensive credibility profiles for entities across the network. The contract implements weighted scoring algorithms and maintains immutable historical records of all interactions.

## Features

- **Multi-Protocol Integration**: Register and manage multiple protocols with customizable weights
- **Weighted Scoring System**: Aggregate trust scores using protocol-specific weights (1-100%)
- **Historical Performance Tracking**: Maintain running averages and complete interaction history
- **Granular Access Control**: Protocol-specific administrators with delegated permissions
- **Immutable Audit Trail**: Complete transparency with timestamped interaction records
- **Flexible Score Management**: Submit and update scores with metadata context
- **Dynamic Protocol Management**: Enable/disable protocols and adjust weights without data loss
- **Batch Score Aggregation**: Efficiently calculate weighted scores across multiple protocols

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Score Range**: 0-100 (inclusive)
- **Weight Range**: 1-100 (percentage-based)
- **Protocol ID Length**: Maximum 64 ASCII characters
- **Protocol Name Length**: Maximum 128 ASCII characters
- **Metadata Length**: Maximum 256 ASCII characters
- **Maximum Protocols per Batch**: 10

## Architecture

### Data Structures

**Protocols Map**
- Stores registered protocol information
- Tracks weight, enabled status, and registration block height

**Trust Scores Map**
- Entity-protocol specific scores
- Interaction count and historical averages
- Last updated block height

**Aggregated Scores Map**
- Weighted composite scores per entity
- Total interaction counts across all protocols
- Protocol participation count

**Interaction History Map**
- Complete audit trail of all score submissions
- Timestamped with block height
- Includes protocol context and metadata

**Protocol Admins Map**
- Authorization registry for protocol administrators
- Enables delegated score submission

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)
- Node.js v16+ (for development tools)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TrustRegistry
```

2. Navigate to the contract directory:
```bash
cd TrustRegistry_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Start local development environment:
```bash
clarinet integrate
```

## Usage Examples

### Registering a Protocol

Only the contract owner can register new protocols:

```clarity
(contract-call? .TrustRegistry register-protocol
    "defi-protocol-v1"
    "DeFi Lending Protocol"
    u30)  ;; 30% weight
```

### Adding a Protocol Administrator

Grant permission to submit scores for a specific protocol:

```clarity
(contract-call? .TrustRegistry add-protocol-admin
    "defi-protocol-v1"
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Submitting a Trust Score

Protocol administrators can submit scores for entities:

```clarity
(contract-call? .TrustRegistry submit-trust-score
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; entity
    "defi-protocol-v1"                           ;; protocol-id
    u85                                          ;; score (0-100)
    "Successful loan repayment, 30 days")        ;; metadata
```

### Batch Updating Aggregated Scores

Calculate weighted score across multiple protocols:

```clarity
(contract-call? .TrustRegistry update-aggregated-score-with-protocols
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    (list
        { protocol-id: "defi-protocol-v1", weight: u30, score: u85 }
        { protocol-id: "nft-marketplace", weight: u25, score: u92 }
        { protocol-id: "dao-voting", weight: u20, score: u78 }
    ))
```

### Querying Trust Scores

Get entity's score on a specific protocol:

```clarity
(contract-call? .TrustRegistry get-trust-score
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "defi-protocol-v1")
```

Get aggregated weighted score:

```clarity
(contract-call? .TrustRegistry get-aggregated-score
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Updating Protocol Weight

Adjust the importance of a protocol in aggregate calculations:

```clarity
(contract-call? .TrustRegistry update-protocol-weight
    "defi-protocol-v1"
    u40)  ;; increase to 40% weight
```

### Disabling a Protocol

Temporarily disable a protocol without removing data:

```clarity
(contract-call? .TrustRegistry set-protocol-status
    "defi-protocol-v1"
    false)  ;; disable
```

## Contract Functions Documentation

### Owner-Only Functions

#### `register-protocol`
Registers a new protocol in the trust registry.

**Parameters:**
- `protocol-id` (string-ascii 64): Unique protocol identifier
- `name` (string-ascii 128): Human-readable protocol name
- `weight` (uint): Protocol weight for scoring (1-100)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u103`: Invalid weight (must be 1-100)
- `u104`: Protocol already exists

#### `update-protocol-weight`
Updates the weight of an existing protocol.

**Parameters:**
- `protocol-id` (string-ascii 64): Protocol to update
- `new-weight` (uint): New weight value (1-100)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u101`: Protocol not found
- `u103`: Invalid weight

#### `set-protocol-status`
Enables or disables a protocol.

**Parameters:**
- `protocol-id` (string-ascii 64): Protocol to update
- `enabled` (bool): New status

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u101`: Protocol not found

#### `add-protocol-admin`
Authorizes an address to submit scores for a protocol.

**Parameters:**
- `protocol-id` (string-ascii 64): Protocol identifier
- `admin` (principal): Address to authorize

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u101`: Protocol not found

#### `remove-protocol-admin`
Revokes protocol administrator privileges.

**Parameters:**
- `protocol-id` (string-ascii 64): Protocol identifier
- `admin` (principal): Address to deauthorize

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner

### Protocol Admin Functions

#### `submit-trust-score`
Submits a trust score for an entity on a specific protocol.

**Parameters:**
- `entity` (principal): Address being scored
- `protocol-id` (string-ascii 64): Protocol identifier
- `score` (uint): Trust score (0-100)
- `metadata` (string-ascii 256): Context information

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Protocol not found or disabled
- `u102`: Invalid score (must be 0-100)
- `u105`: Not authorized as protocol admin

**Side Effects:**
- Updates trust score for entity-protocol pair
- Increments interaction count
- Recalculates historical average
- Records interaction history
- Triggers aggregated score recalculation

### Public Functions

#### `recalculate-aggregated-score`
Updates the timestamp of last calculation for an entity.

**Parameters:**
- `entity` (principal): Address to recalculate

**Returns:** `(response bool uint)`

#### `update-aggregated-score-with-protocols`
Calculates weighted score from provided protocol data.

**Parameters:**
- `entity` (principal): Address being scored
- `protocol-scores` (list): List of protocol score objects containing:
  - `protocol-id` (string-ascii 64)
  - `weight` (uint)
  - `score` (uint)

**Returns:** `(response uint uint)`

**Returns:** Final weighted score

### Read-Only Functions

#### `get-protocol`
Retrieves protocol information.

**Parameters:**
- `protocol-id` (string-ascii 64)

**Returns:** `(response (optional {...}) uint)`

#### `get-trust-score`
Gets entity's score on a specific protocol.

**Parameters:**
- `entity` (principal)
- `protocol-id` (string-ascii 64)

**Returns:** `(response (optional {...}) uint)`

**Response includes:**
- `score`: Current score
- `interaction-count`: Number of interactions
- `last-updated`: Block height of last update
- `historical-average`: Running average score

#### `get-aggregated-score`
Retrieves entity's aggregated weighted score.

**Parameters:**
- `entity` (principal)

**Returns:** `(response (optional {...}) uint)`

**Response includes:**
- `weighted-score`: Calculated aggregate score
- `total-interactions`: Total across all protocols
- `protocol-count`: Number of protocols participated in
- `last-calculated`: Block height of last calculation

#### `get-interaction`
Gets a specific interaction record.

**Parameters:**
- `entity` (principal)
- `interaction-id` (uint)

**Returns:** `(response (optional {...}) uint)`

#### `get-protocol-count`
Returns total number of registered protocols.

**Returns:** `(response uint uint)`

#### `is-protocol-admin`
Checks if an address is authorized for a protocol.

**Parameters:**
- `protocol-id` (string-ascii 64)
- `admin` (principal)

**Returns:** `(response bool uint)`

#### `get-entity-interaction-count`
Gets total interaction count for an entity.

**Parameters:**
- `entity` (principal)

**Returns:** `(response uint uint)`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `TrustRegistry_contract/settings/Testnet.toml`

2. Check the contract:
```bash
clarinet check
```

3. Deploy to testnet:
```bash
clarinet deployments apply --network=testnet
```

### Mainnet Deployment

1. Review and update `TrustRegistry_contract/settings/Mainnet.toml`

2. Perform a final security audit

3. Deploy to mainnet:
```bash
clarinet deployments apply --network=mainnet
```

4. Verify contract on Stacks Explorer

### Post-Deployment Steps

1. Register initial protocols:
```bash
# Example using Stacks CLI
stacks contract-call <contract-address> TrustRegistry register-protocol \
    "protocol-1" "Protocol Name" u50
```

2. Add protocol administrators:
```bash
stacks contract-call <contract-address> TrustRegistry add-protocol-admin \
    "protocol-1" <admin-address>
```

3. Test score submission from authorized admin

4. Monitor contract events and interactions

## Security Notes

### Access Control

- **Owner Privileges**: Only the deploying address can register protocols, modify weights, and manage administrators
- **Protocol Admin Privileges**: Only authorized admins can submit scores for their specific protocol
- **Immutability**: Historical data cannot be deleted, only appended
- **Validation**: All scores and weights are validated against defined ranges

### Best Practices

1. **Protocol Weight Distribution**: Ensure total weights across protocols reflect intended importance
2. **Admin Management**: Regularly audit protocol administrator list
3. **Score Validation**: Implement off-chain validation before submitting scores
4. **Metadata Standards**: Establish consistent metadata formatting for better auditability
5. **Rate Limiting**: Consider implementing off-chain rate limiting for score submissions
6. **Monitoring**: Track unusual patterns in score submissions

### Known Limitations

- **Aggregation Calculation**: The `recalculate-aggregated-score` function currently only updates timestamps. For full aggregation, use `update-aggregated-score-with-protocols` with explicit protocol data
- **List Size**: Batch updates limited to 10 protocols per transaction
- **Historical Data**: No built-in archival mechanism; historical data accumulates indefinitely
- **Cross-Protocol Queries**: Reading scores across multiple protocols requires multiple contract calls

### Audit Recommendations

Before mainnet deployment, ensure:

1. Third-party security audit completed
2. Comprehensive test coverage including edge cases
3. Gas optimization review for batch operations
4. Access control validation
5. Integration testing with dependent protocols

## Error Codes

- `u100`: `err-owner-only` - Caller is not the contract owner
- `u101`: `err-not-found` - Protocol or entity not found
- `u102`: `err-invalid-score` - Score outside valid range (0-100)
- `u103`: `err-invalid-weight` - Weight outside valid range (1-100)
- `u104`: `err-protocol-exists` - Protocol ID already registered
- `u105`: `err-unauthorized` - Caller not authorized as protocol admin

## Development

### Running Tests

```bash
cd TrustRegistry_contract
clarinet test
```

### Local Console

Start interactive Clarinet console:

```bash
clarinet console
```

### Project Structure

```
TrustRegistry/
├── README.md
├── TrustRegistry_contract/
│   ├── contracts/
│   │   └── TrustRegistry.clar
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   ├── tests/
│   ├── Clarinet.toml
│   ├── package.json
│   └── tsconfig.json
```

## License

This project is licensed under the terms specified in the repository.

## Contributing

Contributions are welcome. Please ensure all tests pass and follow the existing code style before submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue in the repository.
