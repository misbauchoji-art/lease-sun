
## Overview

LeaseSun is a blockchain-based platform that tokenizes ownership of solar panels, enabling fractional investment in renewable energy infrastructure. The system allows solar panel owners to list their panels, investors to purchase fractional shares, and automatically distributes energy generation revenue proportionally to token holders.

## Core Features

### Panel Registration & Tokenization
- Solar panel owners register their panels with unique identifiers and specifications
- Each panel is tokenized with a fixed number of shares (10,000 per panel)
- Panel metadata includes capacity, location, installation date, and expected lifetime

### Fractional Ownership Trading
- Investors purchase shares representing fractional ownership in solar panels
- Share transfers between addresses with automatic ownership tracking
- Minimum and maximum share purchase limits to ensure fair distribution

### Revenue Distribution
- Panel owners deposit energy generation revenue into the contract
- Revenue is automatically distributed proportionally to all shareholders
- Shareholders can claim their accumulated earnings at any time
- Transparent tracking of total revenue generated per panel

### Panel Lifecycle Management
- Panel status tracking (active, maintenance, decommissioned)
- Ownership transfer of entire panels between operators
- Panel decommissioning with final revenue settlement
- Historical performance metrics for each panel

## Technical Architecture

### Data Structures
- **Panels Map**: Stores panel details including owner, capacity, location, total shares, and status
- **Share Ownership Map**: Tracks how many shares each address owns for each panel
- **Revenue Claims Map**: Records claimable revenue for each shareholder per panel
- **Panel Metrics Map**: Maintains revenue and performance statistics for each panel

### Key Functions
- `register-panel`: Register new solar panel for tokenization
- `purchase-shares`: Buy fractional ownership shares in a panel
- `transfer-shares`: Transfer share ownership between addresses
- `deposit-revenue`: Panel owners deposit energy generation revenue
- `claim-revenue`: Shareholders withdraw their proportional earnings
- `update-panel-status`: Change panel operational status
- `decommission-panel`: Permanently retire a panel from the system

## Security Features

- Owner-only functions for critical operations
- Share balance validations to prevent overdrafts
- Revenue calculation precision using microcurrency units
- Panel status checks before allowing transactions
- Immutable registration records for transparency

## Use Cases

1. **Individual Investors**: Purchase fractional shares in solar panels without needing rooftop space
2. **Solar Farm Operators**: Tokenize their panel inventory to raise capital for expansion
3. **Community Solar Programs**: Enable neighborhood participation in renewable energy
4. **Green Investment Funds**: Create diversified portfolios of tokenized solar assets
5. **Energy Cooperatives**: Distribute ownership and profits among member communities

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks blockchain wallet for testing

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Contract Constants

- **SHARES_PER_PANEL**: 10,000 shares per panel
- **MIN_SHARE_PURCHASE**: 10 shares minimum per transaction
- **MAX_SHARE_PURCHASE**: 1,000 shares maximum per transaction
- **REVENUE_PRECISION**: 1,000,000 micro-units for accurate distribution

## Error Codes

- `u100`: Unauthorized access
- `u101`: Panel not found
- `u102`: Insufficient shares available
- `u103`: Invalid share amount
- `u104`: Insufficient balance
- `u105`: Panel not active
- `u106`: Panel already exists
- `u107`: No revenue to claim
- `u108`: Invalid panel status
- `u109`: Self-transfer not allowed
- `u110`: Panel capacity must be positive

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome! Please submit pull requests with:
- Clear description of changes
- Test coverage for new features
- Documentation updates where applicable

## Support

For questions or issues, please open an issue on the project repository.
