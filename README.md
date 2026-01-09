A decentralized autonomous organization smart contract designed for nonprofit organizations to manage donations and expenditures through community-driven token voting.

## Overview

This smart contract provides a transparent governance framework for nonprofits, enabling stakeholders to participate in financial decisions. Token holders can propose expenditures, vote on proposals, and track donation flows in a fully auditable manner.

## Core Features

### Governance Token System
- Mint governance tokens to donors and stakeholders
- Token-weighted voting mechanism
- Transfer tokens between participants

### Donation Management
- Accept donations with automatic token allocation
- Track total donations received
- Maintain donor contribution history

### Proposal System
- Create spending proposals with detailed information
- Proposal lifecycle: pending → active → executed/rejected
- Time-bounded voting periods
- Quorum requirements for validity

### Voting Mechanism
- Token-weighted votes (yes/no/abstain)
- One vote per token holder per proposal
- Real-time vote tallying
- Automatic execution after voting period

### Treasury Management
- Track available treasury balance
- Execute approved expenditures
- Maintain spending history
- Built-in financial safeguards

## Technical Specifications

### Data Structures
- **Proposals**: ID, recipient, amount, description, status, timestamps, vote counts
- **Votes**: Voter address, proposal ID, vote type, token weight
- **Donations**: Donor address, amount, timestamp
- **Token Balances**: Address-to-balance mapping

### Access Control
- Contract owner privileges for token minting
- Democratic voting for expenditure decisions
- Public read access for transparency

### Constants
- Voting period duration
- Quorum threshold percentage
- Token allocation ratio per donation

## Usage

### For Donors
1. Send donations to the contract
2. Receive governance tokens proportional to contribution
3. Participate in voting on organizational decisions

### For Administrators
1. Mint additional tokens for stakeholders
2. Monitor proposal creation and execution
3. Ensure organizational transparency

### For Token Holders
1. Create proposals for expenditures
2. Vote on active proposals
3. View proposal outcomes and treasury status

## Security Considerations

- All financial operations are atomic and protected
- Voting power is immutable once cast
- Proposals cannot be modified after creation
- Treasury withdrawals require successful proposal execution

## Development

Built with Clarity smart contract language for Stacks blockchain.

### Prerequisites
- Clarinet CLI
- Clarity understanding

### Commands
```bash
clarinet check       # Validate contract syntax
clarinet test        # Run test suite
clarinet console     # Interactive REPL
```

## License

MIT
