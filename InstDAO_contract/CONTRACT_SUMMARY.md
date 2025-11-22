# InstDAO Smart Contract

## Overview
InstDAO is an institutional governance contract for the Stacks blockchain that enables rule-making and administrative policy approval through faculty-student participation with multi-phase voting mechanics.

## Key Features

### Multi-Phase Voting System
1. **Discussion Phase**: Initial period for proposal discussion
2. **Faculty Voting Phase**: Faculty members cast their votes
3. **Student Voting Phase**: Student members cast their votes
4. **Final Phase**: Proposal completed and results can be evaluated

### Member Management
- **Two Roles**: Faculty (ROLE_FACULTY) and Student (ROLE_STUDENT)
- Members can be registered and deactivated by the contract owner
- Only active members can participate in governance

### Proposal System
- Any active member can create proposals
- Proposals include: title, description, type, and timestamps
- Separate vote tracking for faculty and student constituencies
- Configurable phase durations

### Governance Settings (Configurable)
- `discussion-duration`: ~1 day (144 blocks)
- `voting-duration`: ~2 days per voting phase (288 blocks)
- `faculty-quorum`: 50%
- `student-quorum`: 30%
- `approval-threshold`: 60%

## Public Functions

### Administrative Functions
- `register-member(member: principal, role: uint)` - Register new member (owner only)
- `deactivate-member(member: principal)` - Deactivate a member (owner only)
- `update-setting(setting-name: string-ascii, value: uint)` - Update governance parameters (owner only)

### Proposal Functions
- `create-proposal(title, description, proposal-type)` - Create a new governance proposal
- `advance-phase(proposal-id)` - Move proposal to next phase (after phase duration ends)
- `vote(proposal-id, support: bool)` - Cast vote on a proposal

## Read-Only Functions
- `get-member(member)` - Get member information
- `get-proposal(proposal-id)` - Get proposal details
- `get-vote(proposal-id, voter)` - Get vote record
- `has-voted(proposal-id, voter)` - Check if member has voted
- `get-proposal-count()` - Get total number of proposals
- `get-setting(setting-name)` - Get governance setting value
- `check-proposal-result(proposal-id)` - Calculate if proposal passed
- `get-role-name(role)` - Get role name string

## Voting Mechanics

### Phase Progression
1. Proposals start in Discussion phase
2. After discussion period, advance to Faculty Voting
3. After faculty voting period, advance to Student Voting
4. After student voting period, proposal is Complete

### Vote Counting
- Faculty and student votes are tracked separately
- Each constituency must meet the approval threshold (default 60%)
- Both faculty AND student approval required for proposal to pass
- Prevents double voting in the same phase

## Error Codes
- `ERR_UNAUTHORIZED (u100)` - Caller lacks required permissions
- `ERR_NOT_FOUND (u101)` - Resource not found
- `ERR_ALREADY_EXISTS (u102)` - Resource already exists
- `ERR_INVALID_PHASE (u103)` - Invalid proposal phase
- `ERR_ALREADY_VOTED (u104)` - Member already voted
- `ERR_NOT_MEMBER (u105)` - Caller is not a registered member
- `ERR_PROPOSAL_ENDED (u106)` - Voting period has ended
- `ERR_INVALID_VOTE (u107)` - Invalid vote parameters

## Contract Details
- **Language**: Clarity 3
- **Blockchain**: Stacks
- **Version**: 1.0.0
