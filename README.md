# Smart Contract Public Bridge and Tunnel Inspection System

## Overview

This system provides a comprehensive blockchain-based solution for managing public bridge and tunnel infrastructure inspection, maintenance, and safety protocols. The system consists of five interconnected smart contracts that handle different aspects of infrastructure management.

## System Architecture

### Core Contracts

1. **Bridge Structural Assessment Contract** (`bridge-assessment.clar`)
    - Conducts engineering inspections of bridges and overpasses
    - Records structural integrity ratings
    - Tracks inspection history and findings
    - Manages inspector certifications

2. **Tunnel Safety Monitoring Contract** (`tunnel-monitoring.clar`)
    - Inspects ventilation, lighting, and emergency systems
    - Monitors air quality and safety equipment status
    - Records emergency system functionality tests
    - Tracks compliance with safety standards

3. **Load Capacity Verification Contract** (`load-capacity.clar`)
    - Ensures bridges can safely handle traffic loads and weight limits
    - Records load testing results
    - Manages weight restriction updates
    - Tracks capacity degradation over time

4. **Bridge Maintenance Scheduling Contract** (`maintenance-scheduling.clar`)
    - Coordinates repairs, painting, and structural maintenance
    - Schedules routine and emergency maintenance
    - Tracks maintenance completion and costs
    - Manages contractor assignments

5. **Emergency Bridge Closure Protocol Contract** (`emergency-closure.clar`)
    - Manages temporary closures for safety repairs or weather conditions
    - Coordinates with traffic management systems
    - Records closure reasons and duration
    - Handles emergency response protocols

## Key Features

- **Decentralized Inspection Records**: All inspection data is stored immutably on the blockchain
- **Multi-level Access Control**: Different roles for inspectors, maintenance crews, and administrators
- **Automated Compliance Tracking**: Smart contracts enforce inspection schedules and safety protocols
- **Emergency Response Integration**: Rapid closure protocols for safety incidents
- **Historical Data Preservation**: Complete audit trail of all infrastructure activities

## Data Types

### Infrastructure Types
- Bridges (highway, pedestrian, railway)
- Tunnels (vehicular, pedestrian, utility)
- Overpasses and underpasses

### Inspection Categories
- Structural integrity (1-10 scale)
- Safety systems functionality
- Load capacity ratings
- Maintenance requirements
- Emergency preparedness

### User Roles
- **Inspectors**: Certified professionals who conduct assessments
- **Maintenance Crews**: Teams responsible for repairs and upkeep
- **Administrators**: System managers with full access
- **Emergency Responders**: Personnel authorized for emergency closures

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `npm test`
4. Deploy contracts: `clarinet deploy`

### Usage Examples

#### Recording a Bridge Inspection
\`\`\`clarity
(contract-call? .bridge-assessment record-inspection
u1 ;; bridge-id
u8 ;; structural-rating (1-10)
"Minor concrete spalling observed on south pier"
block-height)
\`\`\`

#### Scheduling Maintenance
\`\`\`clarity
(contract-call? .maintenance-scheduling schedule-maintenance
u1 ;; infrastructure-id
"bridge"
"Concrete repair and repainting"
(+ block-height u1000)) ;; scheduled-block
\`\`\`

#### Emergency Closure
\`\`\`clarity
(contract-call? .emergency-closure initiate-closure
u1 ;; infrastructure-id
"Structural damage from vehicle impact"
u24) ;; estimated-duration-hours
\`\`\`

## Testing

The system includes comprehensive tests using Vitest:

- Unit tests for each contract function
- Integration tests for cross-contract workflows
- Edge case testing for error conditions
- Performance tests for gas optimization

Run tests with: `npm test`

## Security Considerations

- All critical functions require proper authorization
- Input validation prevents malicious data entry
- Emergency functions have additional safeguards
- Audit trails are immutable and transparent

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details
