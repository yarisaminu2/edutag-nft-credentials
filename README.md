# EduTag - NFT Academic Credentials 🗂️

## Overview

EduTag is a blockchain-based system for issuing, verifying, and managing academic credentials as Non-Fungible Tokens (NFTs). Educational institutions can issue verifiable degree tokens that students own permanently, creating an immutable and transparent academic record system.

## System Architecture

The EduTag system consists of two main smart contracts:

### 1. Academic Credentials NFT Contract
- **Purpose**: Core NFT functionality for academic credentials
- **Features**:
  - Mint degree certificates as NFTs
  - Store academic metadata (degree type, institution, graduation date)
  - Transfer ownership capabilities
  - Verify credential authenticity
  - Query student credentials

### 2. Institution Registry Contract
- **Purpose**: Manage authorized educational institutions
- **Features**:
  - Register verified institutions
  - Update institution information
  - Revoke institution authorization
  - Verify institution legitimacy

## Key Features

### 🎓 Credential Types Supported
- Bachelor's Degrees
- Master's Degrees
- Doctoral Degrees (PhD)
- Professional Certificates
- Diplomas

### 🔒 Security Features
- Only authorized institutions can mint credentials
- Immutable credential records
- Cryptographic verification
- Decentralized storage

### 📊 Metadata Storage
Each credential NFT contains:
- Student wallet address
- Institution identifier
- Degree type and field of study
- Graduation date
- Unique credential ID
- Institution digital signature

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Token Standard**: SIP-009 NFT Standard
- **Storage**: On-chain metadata storage

## Use Cases

### For Educational Institutions
- Issue tamper-proof digital degrees
- Reduce administrative costs
- Prevent credential fraud
- Enable instant verification

### For Students/Graduates
- Own permanent, portable credentials
- Share verified credentials instantly
- Build comprehensive academic portfolio
- Eliminate document loss risks

### For Employers/Verifiers
- Instantly verify academic credentials
- Reduce hiring fraud risks
- Streamline background checks
- Access global credential database

## Smart Contract Functions

### Academic Credentials NFT
```clarity
;; Core Functions
(define-public (mint-credential))
(define-read-only (get-credential-details))
(define-read-only (verify-credential))
(define-public (transfer-credential))
```

### Institution Registry
```clarity
;; Core Functions
(define-public (register-institution))
(define-public (update-institution))
(define-read-only (is-authorized-institution))
(define-public (revoke-institution))
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet
- Node.js environment

### Installation
1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `npm test`
4. Deploy contracts: `clarinet deploy`

## Testing

The project includes comprehensive tests for:
- Credential minting functionality
- Institution registration
- Authorization checks
- Error handling
- Edge cases

Run tests with: `clarinet test`

## Contributing

1. Fork the repository
2. Create feature branch
3. Implement changes with tests
4. Submit pull request

## License

This project is licensed under the MIT License.

## Contact

For questions or support, please open an issue in the GitHub repository.

---

*Building the future of academic credential verification through blockchain technology* 🚀
