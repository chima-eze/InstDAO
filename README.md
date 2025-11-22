# InstDAO

Institutional governance contract for rule-making and administrative policy approval featuring faculty-student participation and multi-phase voting mechanics.

## Overview

InstDAO is a decentralized governance smart contract built on the Stacks blockchain using Clarity. It enables institutional decision-making through a structured multi-phase voting system that ensures both faculty and student constituencies have a voice in governance proposals.

The contract implements a democratic governance model with separate voting phases for faculty and students, configurable governance parameters, and comprehensive proposal tracking.

## Features

### Multi-Phase Voting System

The contract implements a four-phase governance process:

1. **Discussion Phase**: Initial period for proposal discussion and review (default: ~1 day / 144 blocks)
2. **Faculty Voting Phase**: Faculty members cast their votes (default: ~2 days / 288 blocks)
3. **Student Voting Phase**: Student members cast their votes (default: ~2 days / 288 blocks)
4. **Final Phase**: Proposal completed and results available for evaluation

### Role-Based Membership

- **Dual Role System**: Separate roles for Faculty and Student members
- **Member Registry**: Tracks member status, role, and join date
- **Access Control**: Only active members can participate in governance
- **Administrative Management**: Contract owner can register and deactivate members

### Proposal Management

- **Open Proposal Creation**: Any active member can create proposals
- **Rich Metadata**: Proposals include title, description, type, and timestamps
- **Separate Vote Tracking**: Independent vote counts for faculty and student constituencies
- **Status Tracking**: Real-time proposal status updates through phases
- **Vote Prevention**: Built-in protection against double voting in the same phase

### Configurable Governance Parameters

- **Discussion Duration**: Time allocated for proposal discussion (default: 144 blocks)
- **Voting Duration**: Time allocated for each voting phase (default: 288 blocks)
- **Faculty Quorum**: Minimum faculty participation requirement (default: 50%)
- **Student Quorum**: Minimum student participation requirement (default: 30%)
- **Approval Threshold**: Percentage needed for proposal approval (default: 60%)

### Democratic Approval Process

- Both faculty and student constituencies must approve proposals
- Separate approval thresholds calculated for each group
- Comprehensive result checking with detailed breakdown
- Prevents proposals from passing without broad institutional support

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

#### Members Map
```clarity
{
    role: uint,          // ROLE_FACULTY (u1) or ROLE_STUDENT (u2)
    active: bool,        // Member status
    joined-at: uint      // Block height when member joined
}
```

#### Proposals Map
```clarity
{
    title: (string-ascii 100),
    description: (string-utf8 500),
    proposer: principal,
    created-at: uint,
    current-phase: uint,
    phase-end-height: uint,
    faculty-yes: uint,
    faculty-no: uint,
    student-yes: uint,
    student-no: uint,
    status: (string-ascii 20),
    proposal-type: (string-ascii 50)
}
```

#### Votes Map
```clarity
{
    vote: bool,          // true for yes, false for no
    phase: uint,         // Phase when vote was cast
    voted-at: uint       // Block height of vote
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or later)
- [Stacks CLI](https://docs.stacks.co/docs/blockchain/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InstDAO
```

2. Navigate to the contract directory:
```bash
cd InstDAO_contract
```

3. Install dependencies (if any):
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering Members

Only the contract owner can register new members:

```clarity
;; Register a faculty member
(contract-call? .InstDAO register-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Register a student member
(contract-call? .InstDAO register-member 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u2)
```

### Creating a Proposal

Any active member can create a proposal:

```clarity
(contract-call? .InstDAO create-proposal
    "Update Academic Calendar"
    "Proposal to adjust the academic calendar for the upcoming semester to accommodate new program requirements."
    "policy-change")
```

### Voting on a Proposal

Members vote during their designated phase:

```clarity
;; Faculty member votes during faculty voting phase
(contract-call? .InstDAO vote u1 true)  ;; Vote yes on proposal #1

;; Student member votes during student voting phase
(contract-call? .InstDAO vote u1 false) ;; Vote no on proposal #1
```

### Advancing Proposal Phases

After each phase duration expires, advance to the next phase:

```clarity
;; Advance from discussion to faculty voting
(contract-call? .InstDAO advance-phase u1)

;; Advance from faculty voting to student voting
(contract-call? .InstDAO advance-phase u1)

;; Advance from student voting to final
(contract-call? .InstDAO advance-phase u1)
```

### Checking Proposal Results

Query the final result of a proposal:

```clarity
(contract-call? .InstDAO check-proposal-result u1)
;; Returns:
;; {
;;     faculty-approval: bool,
;;     student-approval: bool,
;;     overall-passed: bool
;; }
```

### Querying Member Information

```clarity
(contract-call? .InstDAO get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Updating Governance Settings

Only the contract owner can update settings:

```clarity
;; Change approval threshold to 70%
(contract-call? .InstDAO update-setting "approval-threshold" u70)

;; Change voting duration to 3 days (432 blocks)
(contract-call? .InstDAO update-setting "voting-duration" u432)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`register-member (member principal) (role uint)`**
- **Description**: Registers a new member with specified role
- **Access**: Contract owner only
- **Parameters**:
  - `member`: Principal address of the member
  - `role`: Either `u1` (faculty) or `u2` (student)
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_UNAUTHORIZED`, `ERR_ALREADY_EXISTS`, `ERR_INVALID_VOTE`

**`deactivate-member (member principal)`**
- **Description**: Deactivates an existing member
- **Access**: Contract owner only
- **Parameters**:
  - `member`: Principal address of the member to deactivate
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_UNAUTHORIZED`, `ERR_NOT_FOUND`

**`update-setting (setting-name (string-ascii 50)) (value uint)`**
- **Description**: Updates a governance parameter
- **Access**: Contract owner only
- **Parameters**:
  - `setting-name`: Name of the setting to update
  - `value`: New value for the setting
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_UNAUTHORIZED`

#### Proposal Functions

**`create-proposal (title (string-ascii 100)) (description (string-utf8 500)) (proposal-type (string-ascii 50))`**
- **Description**: Creates a new governance proposal
- **Access**: Active members only
- **Parameters**:
  - `title`: Proposal title (max 100 characters)
  - `description`: Detailed description (max 500 characters, UTF-8)
  - `proposal-type`: Category or type of proposal
- **Returns**: `(ok proposal-id)` - ID of the created proposal
- **Errors**: `ERR_NOT_MEMBER`, `ERR_UNAUTHORIZED`

**`advance-phase (proposal-id uint)`**
- **Description**: Advances proposal to the next phase
- **Access**: Anyone (after phase duration expires)
- **Parameters**:
  - `proposal-id`: ID of the proposal to advance
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_NOT_FOUND`, `ERR_INVALID_PHASE`

**`vote (proposal-id uint) (support bool)`**
- **Description**: Casts a vote on a proposal
- **Access**: Active members during their designated voting phase
- **Parameters**:
  - `proposal-id`: ID of the proposal
  - `support`: `true` for yes, `false` for no
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_NOT_FOUND`, `ERR_NOT_MEMBER`, `ERR_UNAUTHORIZED`, `ERR_INVALID_PHASE`, `ERR_PROPOSAL_ENDED`, `ERR_ALREADY_VOTED`

### Read-Only Functions

**`get-member (member principal)`**
- **Description**: Retrieves member information
- **Returns**: `(optional member-data)` or `none`

**`get-proposal (proposal-id uint)`**
- **Description**: Retrieves proposal details
- **Returns**: `(optional proposal-data)` or `none`

**`get-vote (proposal-id uint) (voter principal)`**
- **Description**: Retrieves vote record for a specific voter
- **Returns**: `(optional vote-data)` or `none`

**`has-voted (proposal-id uint) (voter principal)`**
- **Description**: Checks if a member has voted on a proposal
- **Returns**: `bool` - true if voted, false otherwise

**`get-proposal-count ()`**
- **Description**: Returns the total number of proposals created
- **Returns**: `(ok uint)` - total proposal count

**`get-setting (setting-name (string-ascii 50))`**
- **Description**: Retrieves a governance setting value
- **Returns**: `(optional uint)` or `none`

**`check-proposal-result (proposal-id uint)`**
- **Description**: Calculates whether a proposal passed
- **Returns**: `(ok {faculty-approval: bool, student-approval: bool, overall-passed: bool})`
- **Errors**: `ERR_NOT_FOUND`

**`get-role-name (role uint)`**
- **Description**: Converts role number to name
- **Returns**: `(ok "faculty")`, `(ok "student")`, or error
- **Errors**: `(err u999)` for invalid role

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .InstDAO get-proposal-count)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet first

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. **Verify Contract**: Confirm contract deployment on Stacks Explorer

2. **Register Initial Members**: Add founding faculty and student members

3. **Configure Settings**: Adjust governance parameters if needed

4. **Test Functionality**: Create a test proposal and verify all phases work correctly

5. **Document Contract Address**: Record the deployed contract address for frontend integration

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract owner can register/deactivate members and update settings
- **Member Verification**: All governance functions verify member status before execution
- **Phase Enforcement**: Strict phase validation prevents voting outside designated periods

### Vote Integrity

- **Double Vote Prevention**: Members cannot vote twice in the same phase
- **Role-Based Voting**: Faculty can only vote in faculty phase, students in student phase
- **Immutable Votes**: Once cast, votes cannot be changed or deleted

### Timing Mechanisms

- **Block Height Based**: Uses block height for timing, not timestamps
- **Phase Progression**: Phases can only advance after duration expires
- **No Retroactive Changes**: Past votes and phases cannot be modified

### Best Practices

1. **Thoroughly Test**: Always test on devnet and testnet before mainnet deployment
2. **Secure Owner Key**: The contract owner key has significant privileges - store securely
3. **Monitor Proposals**: Regularly check proposal status and voting participation
4. **Backup Data**: Keep off-chain records of important proposals and votes
5. **Review Settings**: Periodically review governance parameters for appropriateness
6. **Member Management**: Maintain accurate member registry and promptly deactivate departed members

### Known Limitations

- **No Vote Changes**: Members cannot change their vote once cast
- **Fixed Phases**: Proposal phases follow a fixed progression (no skipping or reversing)
- **Owner Dependency**: Member management requires owner intervention
- **No Quorum Enforcement**: Contract tracks quorum settings but doesn't enforce them in vote counting
- **String Limits**: Titles limited to 100 ASCII characters, descriptions to 500 UTF-8 characters

### Audit Recommendations

Before production use, consider having the contract audited for:
- Access control vulnerabilities
- Arithmetic overflow/underflow scenarios
- Edge cases in phase transitions
- Vote counting accuracy
- Potential griefing attacks

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR_NOT_FOUND | Resource not found |
| u102 | ERR_ALREADY_EXISTS | Resource already exists |
| u103 | ERR_INVALID_PHASE | Invalid proposal phase |
| u104 | ERR_ALREADY_VOTED | Member already voted in this phase |
| u105 | ERR_NOT_MEMBER | Caller is not a registered member |
| u106 | ERR_PROPOSAL_ENDED | Voting period has ended |
| u107 | ERR_INVALID_VOTE | Invalid vote parameters |

## Constants Reference

### Roles
- `ROLE_FACULTY`: u1
- `ROLE_STUDENT`: u2

### Phases
- `PHASE_DISCUSSION`: u1
- `PHASE_FACULTY_VOTE`: u2
- `PHASE_STUDENT_VOTE`: u3
- `PHASE_FINAL`: u4

### Default Settings
- `discussion-duration`: 144 blocks (~1 day)
- `voting-duration`: 288 blocks (~2 days)
- `faculty-quorum`: 50%
- `student-quorum`: 30%
- `approval-threshold`: 60%

## License

This project is provided as-is for institutional governance use cases. Review and modify according to your institution's needs and legal requirements.

## Contributing

Contributions, issues, and feature requests are welcome. Please ensure all changes are thoroughly tested before submission.

## Support

For questions or issues:
1. Review this documentation thoroughly
2. Check the CONTRACT_SUMMARY.md for additional details
3. Test on devnet/testnet before reporting issues
4. Include relevant error codes and transaction IDs when reporting problems
