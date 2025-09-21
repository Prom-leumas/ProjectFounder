# ProjectFounder

ProjectFounder is an address reputation system smart contract for project founder track record and success scoring on the Stacks blockchain. This contract provides a comprehensive framework for tracking project founders' reputation based on their project history, success rates, and community feedback.

## Features

- **Founder Registration**: Register as a project founder with an initial reputation score
- **Project Management**: Create and track projects with funding goals and status updates
- **Reputation Scoring**: Dynamic scoring system based on project outcomes and community feedback
- **Community Endorsements**: Allow community members to endorse founders with ratings and comments
- **Achievement System**: Award special achievements to founders for notable accomplishments
- **Success Rate Tracking**: Calculate and track founder success rates across all projects
- **Funding Tracking**: Monitor total funding raised by founders across projects

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Scoring System

- **Initial Score**: 50 points (out of 100)
- **Successful Project**: +10 points
- **Failed Project**: -5 points
- **Community Endorsements**: +1 to +3 points based on rating (1-10 scale)
- **Score Range**: 0-100 points

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for development dependencies)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProjectFounder
```

2. Navigate to the contract directory:
```bash
cd ProjectFounder_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet check to validate the contract:
```bash
clarinet check
```

## Usage Examples

### Register as a Founder

```clarity
(contract-call? .ProjectFounder register-founder)
```

### Create a New Project

```clarity
(contract-call? .ProjectFounder create-project
  "DeFi Platform"
  "A decentralized finance platform for Stacks"
  u1000000)
```

### Update Project Status

```clarity
(contract-call? .ProjectFounder update-project-status
  u1
  "successful"
  u1200000)
```

### Endorse a Founder

```clarity
(contract-call? .ProjectFounder endorse-founder
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u8
  "Excellent project execution")
```

## Contract Functions Documentation

### Public Functions

#### `register-founder()`
Registers the caller as a new founder with an initial reputation score of 50.

**Returns**: `(response bool uint)`

#### `create-project(name, description, funding-goal)`
Creates a new project associated with the calling founder.

**Parameters**:
- `name`: (string-ascii 50) - Project name
- `description`: (string-ascii 200) - Project description
- `funding-goal`: uint - Target funding amount

**Returns**: `(response uint uint)` - Project ID on success

#### `update-project-status(project-id, new-status, funding-raised)`
Updates a project's status and funding information. Only callable by the project founder or contract owner.

**Parameters**:
- `project-id`: uint - The project identifier
- `new-status`: (string-ascii 20) - New status ("active", "successful", "failed", "cancelled")
- `funding-raised`: uint - Amount of funding raised

**Returns**: `(response bool uint)`

#### `endorse-founder(founder, score, comment)`
Submit an endorsement for a founder with a rating and comment.

**Parameters**:
- `founder`: principal - The founder being endorsed
- `score`: uint - Rating from 1-10
- `comment`: (string-ascii 100) - Endorsement comment

**Returns**: `(response bool uint)`

#### `award-achievement(founder, achievement-type, value)`
Award an achievement to a founder. Only callable by contract owner.

**Parameters**:
- `founder`: principal - The founder receiving the achievement
- `achievement-type`: (string-ascii 30) - Type of achievement
- `value`: uint - Achievement value/score

**Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-founder-profile(founder)`
Retrieve a founder's complete profile including reputation score and project statistics.

#### `get-project(project-id)`
Get detailed information about a specific project.

#### `get-endorsement(endorser, founder)`
Retrieve an endorsement from a specific endorser for a founder.

#### `get-achievement(founder, achievement-type)`
Get information about a specific achievement awarded to a founder.

#### `get-success-rate(founder)`
Calculate the success rate percentage for a founder based on completed projects.

#### `get-next-project-id()`
Get the next available project ID.

#### `get-contract-owner()`
Get the current contract owner address.

## Data Structures

### Founder Profile
```clarity
{
  reputation-score: uint,
  total-projects: uint,
  successful-projects: uint,
  failed-projects: uint,
  total-funding-raised: uint,
  registration-block: uint,
  last-updated: uint
}
```

### Project
```clarity
{
  founder: principal,
  name: (string-ascii 50),
  description: (string-ascii 200),
  funding-goal: uint,
  funding-raised: uint,
  status: (string-ascii 20),
  creation-block: uint,
  completion-block: (optional uint)
}
```

### Endorsement
```clarity
{
  score: uint,
  comment: (string-ascii 100),
  block-height: uint
}
```

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract ProjectFounder
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply -p mainnet
```

## Security Notes

### Access Controls
- Only registered founders can create projects
- Only project founders or contract owner can update project status
- Founders cannot endorse themselves
- Only contract owner can award achievements

### Input Validation
- Project names must be non-empty
- Funding goals must be greater than zero
- Endorsement scores must be between 1-10
- Reputation scores are capped at 0-100 range

### Error Codes
- `u100`: Unauthorized access
- `u101`: Resource not found
- `u102`: Invalid score provided
- `u103`: Resource already exists
- `u104`: Invalid parameters

### Best Practices
- Always validate project existence before operations
- Check founder registration before project creation
- Monitor reputation score calculations for accuracy
- Implement proper error handling in calling applications

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run `clarinet check` to validate
6. Submit a pull request

## License

This project is open source. Please review the license terms before use.

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or community channels.