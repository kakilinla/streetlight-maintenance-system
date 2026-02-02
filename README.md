
A blockchain-based solution for managing streetlight repair requests and completion reports with full transparency and verification.

## Overview

This smart contract provides a decentralized platform where citizens can submit streetlight repair requests, municipal workers can claim and complete maintenance tasks, and all stakeholders can verify the entire repair lifecycle on-chain. Every action is permanently recorded, creating an auditable trail of municipal infrastructure maintenance.

## Core Features

### Request Management
- Citizens submit repair requests with location details and issue descriptions
- Each request receives a unique identifier for tracking
- Requests contain timestamp, reporter information, and priority level
- Status tracking from submission through completion

### Work Assignment
- Municipal workers claim open repair requests
- Assignment creates accountability through on-chain records
- Workers can update progress during repairs
- Prevents duplicate assignments through claim verification

### Completion Verification
- Workers submit completion reports with repair details
- Reports include timestamp, materials used, and work performed
- Citizens and supervisors can verify completed work
- Payment processing linked to verified completion

### Transparency Layer
- All requests publicly viewable on blockchain
- Complete audit trail of maintenance activities
- Historical data accessible for analysis
- Performance metrics automatically calculated

## Data Structures

The contract maintains several key data maps:
- Repair requests with full metadata
- Worker assignments and claims
- Completion reports and verification status
- Performance statistics per worker
- Priority queues for urgent repairs

## User Roles

**Citizens**: Submit requests, verify completions, view system status

**Maintenance Workers**: Claim requests, update progress, submit completion reports

**Supervisors**: Approve completions, manage worker permissions, generate reports

**System Administrators**: Configure parameters, manage emergency protocols

## Benefits

- **Accountability**: Every action tied to a specific address
- **Transparency**: Public visibility of all maintenance activities
- **Efficiency**: Streamlined request-to-completion workflow
- **Data Integrity**: Immutable records prevent tampering
- **Cost Tracking**: Accurate maintenance cost attribution
- **Performance Metrics**: Objective worker performance data

## Technical Details

Built with Clarity smart contract language on Stacks blockchain, ensuring security through Bitcoin finality while maintaining fast transaction speeds for real-world municipal operations.

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## License

MIT License
