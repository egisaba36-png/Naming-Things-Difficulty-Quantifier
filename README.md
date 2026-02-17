# Naming-Things-Difficulty-Quantifier

## Overview

A Clarity smart contract system that proves Phil Karlton right: "There are only two hard problems in computer science: cache invalidation and naming things."

This project quantifies the difficulty of naming things in software development through two innovative smart contracts that track and measure the evolution of variable names and the accumulation of generic utility files in codebases.

## Problem Statement

Software developers often struggle with naming conventions, leading to:
- Iterative renaming of variables through increasingly verbose variations
- Accumulation of generic "utils" and "helpers" folders where good intentions die
- Loss of semantic meaning through over-abstraction

This system provides on-chain metrics to track these anti-patterns and gamify the awareness of naming difficulties.

## Smart Contracts

### 1. variable-name-iteration-count

Tracks the evolution of variable names through their lifecycle, measuring how many times a variable concept gets renamed before settling on a final name.

**Example progression:**
```
data → userData → userInfo → userProfileData → userProfileInfo → user
```

**Features:**
- Register variable name iterations for a codebase
- Track naming difficulty scores
- Query historical naming patterns
- Calculate average iterations per project

### 2. generic-utils-folder-shame-accumulator

Monitors the proliferation of generic utility files and folders that accumulate in codebases as a measure of technical debt and naming fatigue.

**Common culprits:**
- `helpers.js`
- `utils.ts`
- `common.py`
- `misc.go`

**Features:**
- Register generic file additions
- Track shame accumulation scores
- Identify worst offending projects
- Generate refactoring recommendations

## Technical Architecture

### Data Structures

Both contracts utilize Clarity's native data types:
- Maps for storing project-specific metrics
- Uint types for counting iterations and accumulations
- Principal types for ownership and permissions
- String types for file and variable name tracking

### Core Functions

Each contract implements:
- **Registration functions**: Add new naming iterations or generic files
- **Query functions**: Retrieve metrics and statistics
- **Admin functions**: Manage contract ownership and configuration
- **Calculation functions**: Compute difficulty and shame scores

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Git for version control
- Node.js for testing (optional)

### Setup

```bash
# Clone the repository
git clone https://github.com/egisaba36-png/Naming-Things-Difficulty-Quantifier.git
cd Naming-Things-Difficulty-Quantifier

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### Variable Name Iteration Tracking

```clarity
;; Register a new variable naming iteration
(contract-call? .variable-name-iteration-count register-iteration 
  "my-project" 
  "userData" 
  u5)

;; Query iteration count for a project
(contract-call? .variable-name-iteration-count get-project-iterations "my-project")
```

### Generic Utils Folder Tracking

```clarity
;; Register a generic utility file
(contract-call? .generic-utils-folder-shame-accumulator add-generic-file 
  "my-project" 
  "helpers.js" 
  "javascript")

;; Get shame score for a project
(contract-call? .generic-utils-folder-shame-accumulator get-shame-score "my-project")
```

## Contract Specifications

### Variable Name Iteration Count

- **Max iterations tracked**: 100 per variable
- **Score calculation**: Logarithmic scale based on iteration count
- **Persistence**: Permanent on-chain storage

### Generic Utils Folder Shame Accumulator

- **Max files tracked**: 1000 per project
- **Shame multiplier**: Increases with language-specific weights
- **Severity levels**: Low, Medium, High, Critical

## Development Roadmap

### Phase 1 (Current)
- ✅ Core contract implementation
- ✅ Basic tracking functionality
- ✅ Query interfaces

### Phase 2 (Planned)
- Integration with GitHub API for automated tracking
- Web interface for visualization
- Leaderboard system for shame scores

### Phase 3 (Future)
- Machine learning models for naming suggestions
- Cross-project analytics
- Refactoring automation tools

## Testing

Run the test suite:

```bash
clarinet test
```

Run syntax checks:

```bash
clarinet check
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - See LICENSE file for details

## Acknowledgments

- Phil Karlton for the immortal quote about naming
- The Stacks blockchain community
- All developers who've struggled with naming things

## Contact

For questions or suggestions, please open an issue on GitHub.

---

**Remember**: The two hardest problems in computer science are cache invalidation, naming things, and off-by-one errors.
