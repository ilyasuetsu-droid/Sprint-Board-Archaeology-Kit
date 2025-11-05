# Sprint Board Archaeology Kit

A Clarity smart contract system for excavating and analyzing sprint artifacts from the Done column that never shipped.

## Overview

The Sprint Board Archaeology Kit is a blockchain-based system designed to track, analyze, and manage development stories that completed sprint cycles but never made it to production. This project provides tools to carbon-date "quick fixes" and decode acceptance criteria across development squads.

## System Description

This project consists of two main smart contracts:

### 1. Story Point Carbon Dater
Determines the geological age of development stories marked as "quick fixes" by tracking:
- Story creation timestamps
- Completion timestamps
- Sprint cycle assignments
- Age calculations in standardized time units

### 2. Acceptance Criteria Decoder Ring
Translates ambiguous acceptance criteria (typically marked "TBD") into actionable squad-level interpretations by:
- Storing criteria definitions and translations
- Managing squad-specific interpretations
- Tracking clarity scores and resolution status

## Features

- **Immutable Story Tracking**: All sprint stories are recorded on-chain with complete audit trails
- **Age Calculation**: Automatically calculates story age in standardized "geological" time units
- **Cross-Squad Translation**: Maintains a decentralized dictionary of acceptance criteria interpretations
- **Access Control**: Role-based permissions for archaeologists and squad leads
- **Query Interface**: Rich querying capabilities for analytics and reporting

## Architecture

```
Sprint-Board-Archaeology-Kit/
├── contracts/
│   ├── story-point-carbon-dater.clar
│   └── acceptance-criteria-decoder-ring.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

## Smart Contract Details

### Story Point Carbon Dater

**Key Functions:**
- `register-story`: Records a new story with metadata
- `mark-completed`: Marks a story as done with timestamp
- `calculate-age`: Returns the age of a story in time units
- `get-story-details`: Retrieves complete story information

**Data Structures:**
- Story records with ID, description, points, timestamps, and status
- Age calculations with multiple time unit representations

### Acceptance Criteria Decoder Ring

**Key Functions:**
- `define-criteria`: Creates a new criteria entry
- `add-translation`: Adds squad-specific interpretation
- `update-clarity-score`: Updates how clear the criteria is
- `resolve-criteria`: Marks criteria as fully resolved
- `get-translations`: Retrieves all translations for a criteria

**Data Structures:**
- Criteria definitions with unique identifiers
- Translation mappings per squad
- Clarity scoring system
- Resolution tracking

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Sprint-Board-Archaeology-Kit

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Start Clarinet console
clarinet console

# Deploy to devnet
clarinet integrate
```

## Usage Examples

### Registering a Story

```clarity
(contract-call? .story-point-carbon-dater register-story
  u1
  "Refactor authentication module"
  u5
  u1000000)
```

### Adding Criteria Translation

```clarity
(contract-call? .acceptance-criteria-decoder-ring add-translation
  u1
  "frontend-squad"
  "Implement responsive design for mobile devices")
```

## Testing

Run the test suite:

```bash
npm test
```

Run Clarinet checks:

```bash
clarinet check
```

## Configuration

Project configuration is managed through `Clarinet.toml` and environment-specific settings in the `settings/` directory.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue in the GitHub repository.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
