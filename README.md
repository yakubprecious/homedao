
## Overview

HomeDAO is a decentralized housing cooperative platform built on the Stacks blockchain using Clarity smart contracts. It enables shared ownership of residential properties through a transparent, democratic governance system where members can collectively own, manage, and make decisions about housing assets.

## Key Features

### 🏠 Shared Property Ownership
- Multiple members can collectively own residential properties
- Proportional ownership based on member contributions
- Transparent equity tracking and management

### 🗳️ Democratic Governance
- Member voting on property decisions
- Proposal system for major changes
- Transparent decision-making process

### 💰 Financial Management
- Member contribution tracking
- Maintenance fee collection
- Revenue distribution among members

### 🔐 Secure Membership System
- Member registration and verification
- Role-based permissions
- Secure ownership transfers

## Smart Contract Architecture

The system consists of a single main contract `housing-coop.clar` that handles:

- **Member Management**: Registration, roles, and permissions
- **Property Management**: Adding properties, ownership tracking
- **Governance System**: Proposals, voting, and execution
- **Financial Operations**: Contributions, fees, and distributions

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

1. Clone this repository
2. Navigate to the project directory
3. Install dependencies:
   ```bash
   npm install
   ```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

### Contract Functions

#### Member Management
- `register-member`: Join the cooperative
- `update-member-info`: Update member details
- `get-member`: Retrieve member information

#### Property Operations
- `add-property`: Add a new property to the cooperative
- `contribute-to-property`: Make financial contributions
- `get-property-info`: View property details

#### Governance
- `create-proposal`: Submit proposals for voting
- `vote-on-proposal`: Cast votes on active proposals
- `execute-proposal`: Execute approved proposals

#### Financial
- `collect-maintenance-fee`: Collect monthly maintenance fees
- `distribute-revenue`: Distribute property income among members

## Data Structures

### Member
- Principal address
- Join date
- Total contributions
- Voting power
- Active status

### Property
- Unique property ID
- Address and details
- Total value
- Ownership shares
- Maintenance requirements

### Proposal
- Proposal ID
- Creator
- Description
- Voting deadline
- Vote counts
- Execution status

## Security Features

- Input validation on all public functions
- Access control for sensitive operations
- Ownership verification for property actions
- Vote integrity protection

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run `clarinet check` to validate
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For questions or support, please open an issue in this repository.

---

**Disclaimer**: This is experimental software. Use at your own risk. Always audit smart contracts before deploying to mainnet.