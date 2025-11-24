# On-Chain Intent Router

A decentralized intent-posting and fulfillment protocol built on Stacks (STX) using Clarity v2. This contract enables users to post task-based intents with STX bounty rewards, which solvers can fulfill by submitting proof of completion.

## Overview

On-Chain Intent Router creates a decentralized marketplace for work where users post intents (tasks/requests) with attached STX bounty rewards, solvers discover and fulfill intents by submitting proof of completion, and the smart contract manages reward distribution and intent lifecycle with automatic expiration.

## Features

### Intent Posting Mechanism
- Users post intents with task descriptions and attached STX rewards
- Automatic expiration after ~1 day (720 blocks at 6s block time)
- Unique intent ID tracking with global counter
- Maximum 128 character description length for efficiency

### Solver Fulfillment System
- Solvers can fulfill any active (non-expired) intent
- Submit proof hash (32-byte buffer) with fulfillment
- Atomic STX transfer from contract to solver on completion
- One-time fulfillment per intent (prevents double-solving)

### Intent Lifecycle Management
- Active intents can be fulfilled anytime before expiration
- Expired intents can be cancelled by owner for refund
- Fulfilled intents are locked (no cancellation possible)
- Real-time expiration checks prevent stale fulfillments

### Owner Controls
- Post new intents with custom descriptions
- Cancel expired intents to reclaim bounty
- View full intent details (status, reward, expiration, solver)
- Only owner can cancel their own intents

### Proof Verification
- Solvers submit 32-byte proof hash with fulfillment
- Proof stored on-chain for transparency
- Off-chain verification system can validate against full proof

## Technical Specifications

### Storage
| Variable | Type | Purpose |
|----------|------|---------|
| `intents` | map | Intent records keyed by ID |
| `intent-counter` | data var | Global auto-incrementing intent ID |

### Intent Record Structure
