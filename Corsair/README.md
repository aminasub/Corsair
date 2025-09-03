# 🏴‍☠️ Corsair Smart Contract

A maritime treasure management system for pirate crews built on the Stacks blockchain using Clarity smart contracts.

## ⚓ Overview

Corsair is a decentralized autonomous organization (DAO) smart contract with a swashbuckling theme. It allows a pirate captain to manage a crew, coordinate treasure raids through democratic voting, and handle the crew's shared treasure vault.

## 🗺️ Features

### Core Functionality
- **Crew Management**: Captain can recruit new pirates and maroon (remove) existing crew members
- **Treasure Vault**: Secure storage and management of the crew's collective treasure (STX tokens)
- **Democratic Raids**: Crew members can propose and vote on treasure raids
- **Emergency Powers**: Captain has emergency plunder capabilities for urgent situations

### Key Components
- **Voting System**: Crew consensus-based decision making for raid approvals
- **Time-Limited Parley**: Raid voting has a deadline (144 blocks ≈ 24 hours)
- **Individual Shares**: Track each crew member's contribution to the treasure vault
- **Raid Logging**: Complete history of planned and executed raids

## 🏛️ Contract Architecture

### Constants
- `CAPTAIN`: The contract deployer who has administrative privileges
- Error codes for various failure conditions (400-408 range)

### Data Storage
- **treasure-vault**: Total amount of STX in the vault
- **raid-logbook**: Counter for raid proposals
- **crew-consensus**: Required number of "aye" votes for raid approval (default: 3)

### Key Data Structures

#### Pirate Crew Map
```clarity
pirate-crew: principal -> bool
```
Tracks active crew members.

#### Crew Shares Map
```clarity
crew-shares: principal -> uint
```
Records how much treasure each crew member has contributed.

#### Treasure Raids Map
```clarity
treasure-raids: uint -> {
  quartermaster: principal,
  target: principal,
  loot-amount: uint,
  raid-plan: string,
  aye-votes: uint,
  nay-votes: uint,
  completed: bool,
  planned-at: uint,
  parley-deadline: uint
}
```

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for transactions
- Access to Stacks testnet or mainnet

### Deployment
1. Deploy the contract to Stacks blockchain
2. The deployer automatically becomes the `CAPTAIN`
3. Call `hoist-the-colors` to initialize the pirate ship

## 📜 Function Reference

### Administrative Functions (Captain Only)

#### `hoist-the-colors`
```clarity
(hoist-the-colors)
```
Initializes the pirate ship and adds the captain to the crew.
- **Access**: Captain only
- **Returns**: `(ok true)` on success

#### `recruit-pirate`
```clarity
(recruit-pirate new-mate)
```
Adds a new pirate to the crew.
- **Parameters**: 
  - `new-mate` (principal): Address of the new crew member
- **Access**: Captain only
- **Returns**: `(ok true)` on success

#### `maroon-pirate`
```clarity
(maroon-pirate crew-mate)
```
Removes a crew member (cannot remove the captain).
- **Parameters**: 
  - `crew-mate` (principal): Address of crew member to remove
- **Access**: Captain only
- **Returns**: `(ok true)` on success

#### `emergency-plunder`
```clarity
(emergency-plunder plunder-amount safe-harbor)
```
Captain's emergency function to transfer treasure.
- **Parameters**: 
  - `plunder-amount` (uint): Amount of STX to transfer
  - `safe-harbor` (principal): Destination address
- **Access**: Captain only
- **Returns**: `(ok true)` on success

#### `set-crew-consensus`
```clarity
(set-crew-consensus new-consensus)
```
Changes the required number of votes for raid approval.
- **Parameters**: 
  - `new-consensus` (uint): New minimum vote threshold
- **Access**: Captain only
- **Returns**: `(ok true)` on success

### Crew Functions

#### `stash-treasure`
```clarity
(stash-treasure treasure-amount)
```
Deposits STX into the crew's treasure vault.
- **Parameters**: 
  - `treasure-amount` (uint): Amount of STX to deposit
- **Access**: Anyone
- **Returns**: `(ok treasure-amount)` on success

#### `plan-raid`
```clarity
(plan-raid target loot-amount raid-plan)
```
Proposes a new treasure raid for crew voting.
- **Parameters**: 
  - `target` (principal): Target address for the raid
  - `loot-amount` (uint): Amount of STX to send
  - `raid-plan` (string-ascii 256): Description of the raid plan
- **Access**: Crew members only
- **Returns**: `(ok raid-id)` on success

#### `cast-vote`
```clarity
(cast-vote raid-id vote-aye)
```
Vote on a raid proposal during the parley period.
- **Parameters**: 
  - `raid-id` (uint): ID of the raid to vote on
  - `vote-aye` (bool): `true` for aye, `false` for nay
- **Access**: Crew members only (one vote per raid)
- **Returns**: `(ok true)` on success

#### `execute-raid`
```clarity
(execute-raid raid-id)
```
Executes an approved raid (transfers treasure to target).
- **Parameters**: 
  - `raid-id` (uint): ID of the approved raid
- **Access**: Crew members only
- **Requirements**: 
  - Must have enough "aye" votes (≥ crew-consensus)
  - More "aye" than "nay" votes
  - Raid not already completed
- **Returns**: `(ok true)` on success

### Read-Only Functions

#### `get-treasure-vault`
Returns the total amount of STX in the vault.

#### `get-crew-share`
```clarity
(get-crew-share pirate)
```
Returns how much treasure a specific pirate has contributed.

#### `is-crew-member`
```clarity
(is-crew-member pirate)
```
Checks if an address is a crew member.

#### `get-raid-details`
```clarity
(get-raid-details raid-id)
```
Returns complete details of a specific raid.

#### `get-raid-logbook`
Returns the current raid counter (total raids proposed).

#### `get-crew-consensus`
Returns the current voting threshold for raid approval.

#### `get-vote-record`
```clarity
(get-vote-record raid-id pirate)
```
Checks if a pirate has voted on a specific raid.

## 🗳️ Voting Mechanics

1. **Proposal**: Any crew member can propose a raid using `plan-raid`
2. **Parley Period**: Crew has 144 blocks (~24 hours) to vote
3. **Voting**: Each crew member can cast one vote per raid (`cast-vote`)
4. **Approval Requirements**: 
   - Must meet minimum `crew-consensus` threshold
   - Must have more "aye" than "nay" votes
5. **Execution**: Any crew member can execute approved raids

## ⚠️ Error Codes

- `u400`: Captain-only function called by non-captain
- `u401`: Function requires crew membership
- `u402`: Insufficient doubloons (STX) in vault
- `u403`: Invalid loot amount (must be > 0)
- `u404`: Raid not found
- `u405`: Raid already completed
- `u406`: Parley (voting) period has ended
- `u407`: Pirate has already voted on this raid
- `u408`: Raid not approved (insufficient votes)

## 🔒 Security Features

- **Access Control**: Clear separation between captain and crew privileges
- **Time Limits**: Voting deadlines prevent indefinite pending raids
- **Vote Tracking**: Prevents double-voting
- **Balance Checks**: Ensures sufficient funds before raid execution
- **Immutable Records**: All raids and votes are permanently recorded

## 💡 Usage Examples

### Setting up a new crew
```clarity
;; 1. Captain deploys contract and initializes
(contract-call? .pirate-vault hoist-the-colors)

;; 2. Recruit crew members
(contract-call? .pirate-vault recruit-pirate 'SP1ABC...)
(contract-call? .pirate-vault recruit-pirate 'SP2DEF...)

;; 3. Crew members contribute treasure
(contract-call? .pirate-vault stash-treasure u1000000) ;; 1 STX
```

### Planning and executing a raid
```clarity
;; 1. Propose a raid
(contract-call? .pirate-vault plan-raid 'SP3TARGET... u500000 "Raid on merchant vessel")

;; 2. Crew votes (during parley period)
(contract-call? .pirate-vault cast-vote u1 true)  ;; Aye vote
(contract-call? .pirate-vault cast-vote u1 false) ;; Nay vote

;; 3. Execute if approved
(contract-call? .pirate-vault execute-raid u1)
```

## 🧪 Testing

Recommended test scenarios:
- Crew recruitment and removal
- Treasure stashing and vault management
- Raid proposal, voting, and execution flow
- Error conditions (insufficient funds, unauthorized access, etc.)
- Time-based voting deadlines

## 🤝 Contributing

This is a demonstration contract showcasing Clarity smart contract development. Feel free to fork and modify for your own pirate adventures!