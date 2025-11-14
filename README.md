
## Overview

OrganX is a transparent and decentralized organ donor registry system built on the Stacks blockchain using Clarity smart contracts. The system ensures fair and transparent allocation of organs to recipients based on medical compatibility, urgency, and waiting time.

## Features

### Core Functionality
- **Donor Registration**: Donors can register their organs for donation with detailed medical information
- **Recipient Registration**: Recipients can register for organ waiting lists with their medical requirements
- **Transparent Allocation**: Automated matching system based on compatibility, urgency, and time waiting
- **Medical Verification**: Only authorized medical institutions can verify and process organ allocations
- **Immutable Records**: All transactions and allocations are permanently recorded on the blockchain

### Key Components
- **Donor Management**: Register donors with organ availability and medical data
- **Recipient Management**: Maintain waiting lists with priority scoring
- **Matching Algorithm**: Automated compatibility checking and priority-based allocation
- **Medical Institution Authorization**: Restricted access for verified medical providers
- **Audit Trail**: Complete transparency of all organ allocation decisions

## System Design

### Smart Contract Architecture
- Single contract design focusing on core organ registry functionality
- No external dependencies or cross-contract calls
- Clean separation of donor, recipient, and allocation logic
- Built-in authorization system for medical institutions

### Data Structures
- Donor profiles with organ availability and medical information
- Recipient profiles with organ needs and priority scores
- Allocation records with complete audit trails
- Medical institution registry for authorization

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation
```bash
git clone <repository-url>
cd OrganX
npm install
```

### Development
```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## Usage

### For Donors
1. Register as a donor with medical information
2. Specify which organs are available for donation
3. Update medical status as needed

### For Recipients
1. Register as a recipient with medical requirements
2. Join waiting lists for needed organs
3. Receive notifications when matches are found

### For Medical Institutions
1. Get authorized by contract administrator
2. Verify donor and recipient medical information
3. Process organ allocations when matches are found

## Security Features

- **Multi-signature Authorization**: Critical operations require multiple approvals
- **Medical Verification**: Only verified institutions can process allocations
- **Immutable Audit Trail**: All decisions are permanently recorded
- **Privacy Protection**: Medical data is secured while maintaining transparency
- **Access Control**: Role-based permissions for different system participants

## Transparency & Trust

OrganX leverages blockchain technology to create an unprecedented level of transparency in organ allocation:

- **Public Allocation Records**: All allocation decisions are visible on the blockchain
- **Fair Matching Algorithm**: Open-source algorithm ensures fair prioritization
- **Immutable History**: No possibility of tampering with allocation records
- **Community Oversight**: Public verification of system operations

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure `clarinet check` passes
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This is a demonstration system for educational purposes. Real-world organ donation systems require extensive medical, legal, and regulatory compliance that goes beyond this implementation.