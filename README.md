# Skilltag - Informal Worker Registry

A decentralized platform for workers to create, manage, and verify skill profiles with peer endorsements on the Stacks blockchain.

## Overview

Skilltag enables workers to build portable, verified skill profiles that can be endorsed by peers and automatically verified through a reputation-based system. Workers can register, add skills, receive endorsements, and build verifiable credentials for their expertise.

## Features

- **Worker Registration**: Create comprehensive worker profiles with personal information
- **Skill Management**: Add, categorize, and describe professional skills
- **Peer Endorsements**: Workers can endorse each other's skills to build credibility
- **Automatic Verification**: Skills become verified once they reach minimum endorsement threshold
- **Manual Verification**: Additional verification methods for enhanced credibility
- **Reputation System**: Dynamic reputation scoring based on verified skills and activity
- **Profile Management**: Update profiles and manage account status

## Contract Functions

### Public Functions

#### Worker Management
- `register-worker(name, bio, location)` - Register as a new worker (requires platform fee)
- `update-worker-profile(name, bio, location)` - Update your profile information
- `deactivate-worker()` - Deactivate your worker account

#### Skill Management
- `add-skill(skill-name, skill-category, proficiency-level, years-experience, description)` - Add a new skill
- `endorse-skill(skill-id)` - Endorse another worker's skill
- `verify-skill-manual(skill-id, verification-method)` - Manually verify a skill

### Read-Only Functions
- `get-worker(worker-id)` - Get worker profile by ID
- `get-worker-by-address(owner)` - Get worker profile by Stacks address
- `get-skill(skill-id)` - Get skill details by ID
- `get-worker-skill(worker-id, skill-name)` - Get specific skill for a worker
- `get-skill-endorsement(skill-id, endorser)` - Get endorsement details
- `get-skill-verification(skill-id)` - Get verification details
- `get-platform-stats()` - Get platform statistics
- `calculate-worker-reputation(worker-id)` - Calculate reputation score

## Usage Examples

### 1. Register as a Worker
```clarity
(contract-call? .Skilltag register-worker 
  "John Doe" 
  "Experienced full-stack developer with 5+ years in web development" 
  "San Francisco, CA")
```

### 2. Add a Skill
```clarity
(contract-call? .Skilltag add-skill 
  "JavaScript" 
  "Programming" 
  u4 
  u5 
  "Expert in modern JavaScript frameworks including React and Node.js")
```

### 3. Endorse a Skill
```clarity
(contract-call? .Skilltag endorse-skill u1)
```

### 4. Get Worker Profile
```clarity
(contract-call? .Skilltag get-worker u1)
```

## Verification System

Skills are automatically verified when they receive the minimum number of endorsements (default: 3). The system considers:

- **Endorsement Count**: Number of unique endorsers
- **Credibility Score**: Based on endorser's reputation
- **Self-Endorsement Prevention**: Workers cannot endorse their own skills
- **Duplicate Prevention**: Each worker can only endorse a skill once

## Reputation Scoring

Worker reputation is calculated based on:
- Verified skills (10 points each)
- Total skills (2 points each)
- Platform activity and engagement

## Platform Economics

- **Registration Fee**: 1 STX (1,000,000 microSTX)
- **Endorsements**: Free to give and receive
- **Verification**: Automatic when thresholds are met

## Error Codes

- `u100`: Not authorized
- `u101`: Worker not found
- `u102`: Skill not found
- `u103`: Already exists
- `u104`: Invalid input
- `u105`: Self-endorsement not allowed
- `u106`: Already endorsed
- `u107`: Insufficient endorsements for verification

## Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)
- Node.js (for tests)

### Setup
1. Clone the repository
2. Install Clarinet
3. Run `clarinet check` to verify contract syntax
4. Run `npm install && npm test` for unit tests

### Testing
```bash
clarinet check
npm test
```

## License

MIT License - see LICENSE file for details
