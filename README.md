# Hackathon Participation Trophy Generator

## Overview

The Hackathon Participation Trophy Generator is a blockchain-based commemoration system that immortalizes projects built during hackathons—those ambitious 48-hour sprints that birth code destined to remain untouched once the caffeine wears off. This smart contract platform celebrates the hackathon spirit by tracking participation, analyzing commit patterns, and measuring the inevitable enthusiasm decay that follows every closing ceremony.

## Concept

This system commemorates the universal hackathon experience: the explosive energy at kickoff, the pizza-fueled midnight commits, the triumphant demo, and the post-event reality where "I'll definitely maintain this" transforms into "What was my GitHub password again?"

## Smart Contracts

### 1. Pizza-Fueled Commit Analyzer

This contract tracks and analyzes the relationship between code quality and the time elapsed since the last pizza slice was consumed. Research has consistently shown an inverse relationship: the longer since the last slice, the more creative (read: questionable) the coding decisions become.

**Key Features:**
- Records commit timestamps and pizza consumption events
- Calculates quality correlation metrics
- Tracks the "Pizza-to-Bug Ratio"
- Identifies peak productivity windows (usually between slices 2-4)
- Awards badges for commits made during critical low-pizza states

**Core Functionality:**
- Register hackathon participants
- Log pizza consumption events with timestamps
- Record commits with quality metrics
- Calculate correlation between pizza timing and code quality
- Generate participation trophies based on dedication (and hunger management)

### 2. Post-Event Motivation Decay Tracker

This contract scientifically measures the enthusiasm drop-off rate following hackathon events. Starting at 100% during the closing ceremony ("We're going to ship this next week!"), the motivation reliably reaches 0% by Tuesday morning when reality and sleep deprivation catch up.

**Key Features:**
- Tracks motivation levels over time
- Measures decay rate per participant
- Compares promised features vs. actual implementation
- Awards "Honesty Badges" for realistic expectations
- Generates decay curves for statistical analysis

**Core Functionality:**
- Record initial enthusiasm metrics at event conclusion
- Track daily motivation check-ins
- Log repository activity post-event
- Calculate decay constants
- Issue commemorative NFTs for those who lasted more than 72 hours
- Award special recognition for projects that survive past the first week

## Technical Architecture

### Data Structures

**Participant Profile:**
- Address
- Hackathon name and date
- Total commits
- Pizza consumption log
- Motivation decay coefficient
- Trophy collection

**Pizza Event:**
- Timestamp
- Slice count
- Commit quality before/after
- Code complexity metrics

**Motivation Checkpoint:**
- Timestamp
- Self-reported enthusiasm (1-100)
- Repository activity
- Days since event
- Reality check status

### Smart Contract Interactions

Both contracts operate independently without cross-contract calls or trait dependencies, maintaining simple, clean implementations focused on their core mission: celebrating the beautiful chaos of hackathon development.

## Use Cases

1. **Hackathon Organizers**: Issue participation trophies and track event impact
2. **Participants**: Collect badges and prove their dedication (or caffeine tolerance)
3. **Researchers**: Study the correlation between pizza and productivity
4. **Teams**: Compare motivation decay rates (competitive procrastination)
5. **Future Employers**: Verify someone's ability to function on minimal sleep

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing
- Access to a pizza delivery service (for authentic testing)
- Realistic expectations about post-hackathon productivity

### Installation

```bash
# Clone the repository
git clone https://github.com/manakala237-pixel/Hackathon-Participation-Trophy-Generator.git

# Navigate to project directory
cd Hackathon-Participation-Trophy-Generator

# Check contracts
clarinet check

# Run tests
clarinet test

# Start local development network
clarinet integrate
```

### Configuration

Edit `Clarinet.toml` to configure contract deployment settings for different networks (Mainnet, Testnet, Devnet).

## Testing

The project includes comprehensive unit tests for both contracts:

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test --filter pizza-fueled-commit-analyzer
clarinet test --filter post-event-motivation-decay-tracker
```

## Deployment

Deploy to testnet:
```bash
clarinet deploy --testnet
```

Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome, especially if made within 48 hours of a hackathon while surviving on pizza and energy drinks. All PRs must include:

- Clear description of changes
- Unit tests
- Proof of pizza consumption (optional but encouraged)
- Honest assessment of whether you'll maintain this code

## License

MIT License - Because let's be honest, you're probably not coming back to this anyway.

## Acknowledgments

- Every hackathon participant who said "I'll clean this up later"
- Pizza delivery drivers who enable 2 AM commits
- Energy drink companies for obvious reasons
- The inevitable Tuesday morning reality check

## Project Status

**Current Phase:** Active Development (72-hour countdown started)

**Motivation Level:** 87% (decreasing daily)

**Pizza Slices Consumed:** Classified

**Likelihood of Maintenance:** To be determined

---

*Built during a hackathon. Documented during the brief window between enthusiasm and acceptance.*
