# Pharmaceutical Drug Development Lifecycle Management System

## Overview

This smart contract implements a comprehensive blockchain-based system for managing the complete pharmaceutical drug development pipeline. It tracks drugs from initial discovery through regulatory approval and market release, ensuring transparency, immutability, and accountability across all development phases.

## Features

- Complete drug lifecycle tracking from discovery to market approval
- Clinical trial management with participant and budget tracking
- Research data verification with cryptographic hashing
- Investment and funding round tracking
- Regulatory submission and approval workflow
- Role-based access control for researchers and regulators
- Patent duration management
- Audit trail for all development activities

## System Architecture

### Core Components

1. **Drug Registry**: Central repository for all registered pharmaceutical compounds
2. **Trial Registry**: Clinical trial management and tracking system
3. **Research Registry**: Scientific data verification and peer review ledger
4. **Funding Registry**: Investment tracking and financial management
5. **Submission Registry**: Regulatory approval workflow management

### Development Phases

The system tracks drugs through seven distinct phases:

- Phase 0: Discovery
- Phase 1: Preclinical
- Phase 2: Clinical Trial Phase I
- Phase 3: Clinical Trial Phase II
- Phase 4: Clinical Trial Phase III
- Phase 5: Regulatory Review
- Phase 6: Market Approved

### Trial Status Codes

- Planned (0)
- Active (1)
- Completed (2)
- Suspended (3)
- Terminated (4)

## Access Control

The contract implements role-based access control with two primary roles:

- **Researchers**: Can register drugs, submit research data, initiate trials, and submit for approval
- **Regulators**: Can approve regulatory submissions and grant final market approval

The contract owner has full administrative privileges and can authorize new researchers and regulators.

## System Constraints

- Maximum patent duration: 5,256,000 blocks
- Maximum trial participants: 100,000
- Maximum funding amount: 1,000,000,000,000 micro-STX
- Drug name length: 100 characters
- Submission category length: 50 characters
- Trial results length: 500 characters

## Public Functions

### Administrative Functions

#### authorize-researcher
```clarity
(authorize-researcher (address principal))
```
Grants researcher authorization to a principal address. Only callable by contract owner.

#### authorize-regulator
```clarity
(authorize-regulator (address principal))
```
Grants regulatory authority authorization to a principal address. Only callable by contract owner.

### Drug Management Functions

#### register-drug
```clarity
(register-drug (drug-name (string-ascii 100)) (patent-duration uint))
```
Registers a new pharmaceutical compound in the development pipeline. Requires researcher access.

**Parameters:**
- `drug-name`: Name of the drug compound (1-100 characters)
- `patent-duration`: Duration of patent protection in blocks

**Returns:** Drug ID (uint)

#### advance-phase
```clarity
(advance-phase (drug-id uint))
```
Advances a drug to the next development phase. Only callable by the lead developer.

**Parameters:**
- `drug-id`: Unique identifier for the drug

**Returns:** New phase number (uint)

### Research Functions

#### submit-research
```clarity
(submit-research (drug-id uint) (hash (buff 32)))
```
Submits research data with cryptographic hash for verification.

**Parameters:**
- `drug-id`: Drug identifier
- `hash`: 32-byte cryptographic hash of research data

**Returns:** Research data ID (uint)

#### verify-research
```clarity
(verify-research (data-id uint))
```
Verifies submitted research data after peer review. Requires researcher access.

**Parameters:**
- `data-id`: Research data identifier

**Returns:** Boolean success indicator

### Clinical Trial Functions

#### start-trial
```clarity
(start-trial (drug-id uint) (trial-phase uint) (participant-count uint) (trial-budget uint))
```
Initiates a new clinical trial for a drug compound. Only callable by lead developer.

**Parameters:**
- `drug-id`: Drug identifier
- `trial-phase`: Clinical trial phase (2, 3, or 4)
- `participant-count`: Number of trial participants
- `trial-budget`: Budget allocation in micro-STX

**Returns:** Trial ID (uint)

#### complete-trial
```clarity
(complete-trial (trial-id uint) (trial-results (string-ascii 500)))
```
Completes an active clinical trial and records results.

**Parameters:**
- `trial-id`: Trial identifier
- `trial-results`: Summary of trial outcomes (up to 500 characters)

**Returns:** Boolean success indicator

### Investment Functions

#### invest
```clarity
(invest (drug-id uint) (investment-amount uint))
```
Records an investment contribution for drug development. Callable by any principal.

**Parameters:**
- `drug-id`: Drug identifier
- `investment-amount`: Investment amount in micro-STX

**Returns:** Funding round ID (uint)

### Regulatory Functions

#### submit-for-approval
```clarity
(submit-for-approval (drug-id uint) (submission-category (string-ascii 50)))
```
Submits a drug for regulatory approval review. Requires drug to be in regulatory review phase or later.

**Parameters:**
- `drug-id`: Drug identifier
- `submission-category`: Type of regulatory submission

**Returns:** Submission ID (uint)

#### approve-submission
```clarity
(approve-submission (submission-id uint))
```
Approves a regulatory submission and updates drug status to market approved. Requires regulator access.

**Parameters:**
- `submission-id`: Submission identifier

**Returns:** Boolean success indicator

## Read-Only Functions

### get-drug
```clarity
(get-drug (drug-id uint))
```
Retrieves complete drug information by ID.

### get-trial
```clarity
(get-trial (trial-id uint))
```
Retrieves complete trial information by ID.

### get-research
```clarity
(get-research (data-id uint))
```
Retrieves research data information by ID.

### get-funding
```clarity
(get-funding (round-id uint))
```
Retrieves funding round information by ID.

### get-submission
```clarity
(get-submission (submission-id uint))
```
Retrieves regulatory submission information by ID.

### get-drug-count
```clarity
(get-drug-count)
```
Returns total number of registered drugs.

### get-trial-count
```clarity
(get-trial-count)
```
Returns total number of clinical trials.

### is-approved
```clarity
(is-approved (drug-id uint))
```
Checks if a drug has received regulatory approval.

### get-drug-phase
```clarity
(get-drug-phase (drug-id uint))
```
Gets current development phase for a drug.

### get-drug-funding
```clarity
(get-drug-funding (drug-id uint))
```
Gets total accumulated funding for a drug.

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (100)`: Caller lacks required permissions
- `ERR-DRUG-NOT-FOUND (101)`: Drug ID does not exist
- `ERR-INVALID-PHASE (102)`: Invalid development phase
- `ERR-INSUFFICIENT-FUNDS (103)`: Insufficient funding for operation
- `ERR-ALREADY-EXISTS (104)`: Entity already exists
- `ERR-INVALID-TRANSITION (105)`: Invalid state transition
- `ERR-APPROVAL-REQUIRED (106)`: Operation requires approval
- `ERR-TRIAL-ACTIVE (107)`: Trial is currently active
- `ERR-INVALID-PARAMETERS (108)`: Invalid function parameters
- `ERR-INVALID-ADDRESS (109)`: Invalid principal address

## Usage Example

### Registering a New Drug

```clarity
;; Authorize a researcher (contract owner only)
(contract-call? .pharma-contract authorize-researcher 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Register a new drug with 10-year patent (5,256,000 blocks)
(contract-call? .pharma-contract register-drug "Compound-X-2025" u5256000)
;; Returns: (ok u1)
```

### Conducting a Clinical Trial

```clarity
;; Invest in the drug first
(contract-call? .pharma-contract invest u1 u50000000)

;; Start Phase II clinical trial
(contract-call? .pharma-contract start-trial u1 u3 u500 u10000000)
;; Returns: (ok u1)

;; Complete the trial with results
(contract-call? .pharma-contract complete-trial u1 "Trial demonstrated 85% efficacy with minimal adverse effects in 500 participants over 12 months.")
;; Returns: (ok true)
```

### Regulatory Approval Process

```clarity
;; Advance through phases
(contract-call? .pharma-contract advance-phase u1)

;; Submit for regulatory approval
(contract-call? .pharma-contract submit-for-approval u1 "New Drug Application")
;; Returns: (ok u1)

;; Regulator approves submission
(contract-call? .pharma-contract approve-submission u1)
;; Returns: (ok true)
```

## Security Considerations

- All write operations require appropriate role-based permissions
- Drug advancement requires lead developer authorization
- Trial budgets must be covered by existing funding
- Research data uses cryptographic hashing for integrity verification
- State transitions are validated to prevent invalid progressions
- All inputs are validated against system constraints

## Data Integrity

The contract ensures data integrity through:

- Immutable blockchain storage
- Cryptographic hash verification for research data
- Sequential ID generation with counters
- State machine validation for phase transitions
- Audit trails with block height timestamps