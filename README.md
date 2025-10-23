# Decentralized Construction Materials Marketplace

## Overview

A peer-to-peer marketplace for buying and selling construction materials with quality verification and logistics coordination built on the Stacks blockchain using Clarity smart contracts.

## Market Context

- **Market Size**: $500B annually in construction materials
- **Problem**: Inefficiencies cost 15-20% in excess spending
- **Solution**: Blockchain-based marketplace enabling direct transactions with verified quality and coordinated logistics

## Real-World Application

Contractors can buy excess inventory from other projects at 30% discounts through a verified blockchain marketplace, reducing waste and improving cost efficiency across the construction industry.

## Features

### Material Inventory Management
- List available construction materials with detailed specifications
- Track material quantities, quality grades, and certifications
- Real-time inventory updates

### Bidding & Negotiation System
- Submit and manage bids on listed materials
- Automated bid matching and negotiation
- Transparent pricing mechanism

### Quality Verification
- IoT sensor integration for material quality tracking
- Immutable quality certification records
- Third-party verification support

### Logistics Coordination
- Delivery scheduling and tracking
- Carrier coordination
- Location-based matching

### Payment Settlement
- Escrow-based payment system
- Automated release on delivery confirmation
- Dispute resolution mechanism

## Smart Contract

### material-inventory-tracker.clar

Core contract managing:
- Material listings with specifications
- Bid and negotiation lifecycle
- Quality verification records
- Delivery coordination
- Payment settlement

## Technical Architecture

### Data Structures
- **Materials Map**: Stores material listings with specifications
- **Bids Map**: Tracks all bid submissions and statuses
- **Quality Records Map**: Maintains verification data
- **Delivery Tracking Map**: Coordinates logistics

### Key Functions
- `list-material`: Create new material listing
- `place-bid`: Submit bid on available materials
- `verify-quality`: Record quality verification
- `coordinate-delivery`: Manage delivery logistics
- `settle-payment`: Process escrow and payment release

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for transactions
- Node.js for testing

### Installation

```bash
# Clone the repository
git clone https://github.com/suliamonlambo/Decentralized-construction-materials-marketplace.git

# Navigate to project directory
cd Decentralized-construction-materials-marketplace

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local development environment
clarinet integrate
```

## Usage Example

```clarity
;; List construction material
(contract-call? .material-inventory-tracker list-material
    "Premium Concrete Mix"
    u10000  ;; 10,000 units
    u50     ;; $50 per unit
    "Grade A, 3000 PSI"
)

;; Place bid on material
(contract-call? .material-inventory-tracker place-bid
    u1      ;; material-id
    u48     ;; bid price per unit
    u5000   ;; quantity requested
)

;; Verify quality
(contract-call? .material-inventory-tracker verify-quality
    u1
    "IoT-Verified: Grade A confirmed"
)
```

## Security Considerations

- All transactions require appropriate authorization
- Quality verification requires trusted oracle or verifier role
- Escrow protects both buyers and sellers
- Immutable audit trail for all transactions

## Roadmap

- [x] Core marketplace functionality
- [x] Bidding and negotiation system
- [x] Quality verification integration
- [ ] Advanced IoT sensor integration
- [ ] Multi-signature escrow
- [ ] Insurance integration
- [ ] Mobile application

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Contact

For questions and support, please open an issue in the GitHub repository.

---

**Built with Clarity on Stacks Blockchain**
