## Description

This PR introduces a blockchain-based coalition loyalty program that unites independent local businesses, enabling customers to earn and redeem rewards across multiple merchants. The system strengthens local economies by creating a unified rewards ecosystem accessible to small businesses without enterprise-level costs.

## Contracts Added

### rewards-engine.clar (236 lines)

Core loyalty points system featuring:
- **Points Issuance**: Awards loyalty points based on purchase amounts with merchant-specific earning rates
- **Tiered Membership System**: Four-tier structure (Bronze, Silver, Gold, Platinum) with progressive benefits based on annual spending
- **Flexible Redemption**: Customers can redeem points at any participating merchant in the coalition
- **Promotional Campaigns**: Merchants can create time-bound campaigns with custom point multipliers
- **Fraud Prevention**: Built-in anomaly detection that flags suspicious point accumulation patterns
- **Purchase & Redemption History**: Complete transaction tracking for transparency and auditing
- **Dynamic Tier Multipliers**: Automatic bonus points based on customer loyalty level

**Key Functions:**
- `register-merchant`: Onboard merchants with custom earning rates
- `issue-points`: Award points for verified purchases with tier-based multipliers
- `redeem-points`: Enable cross-merchant point redemption
- `create-promotion`: Set up promotional campaigns to drive traffic

### merchant-network.clar (294 lines)

Merchant operations and community features:
- **Simple Enrollment**: Small business-friendly onboarding with size-based contribution rates
- **Merchant Analytics**: Track transaction averages, customer counts, and monthly revenue
- **Rewards Pool Management**: Equitable contribution system scaled to business size (micro/small/medium)
- **Cross-Promotion System**: Facilitate partnerships between complementary businesses
- **Community Events**: Organize and promote local events through the network
- **Customer Feedback**: Verified review system with average rating calculations
- **Local Economy Tracking**: Measure total impact and money retained in the local economy
- **Privacy-Preserving Analytics**: Aggregate insights that protect individual customer privacy

**Key Functions:**
- `enroll-merchant`: Register new businesses with appropriate size classification
- `record-transaction`: Log transactions and update analytics in real-time
- `contribute-to-pool`: Allow merchants to fund shared rewards pool
- `create-cross-promotion`: Build strategic partnerships between local businesses
- `organize-community-event`: Coordinate community engagement initiatives
- `submit-customer-feedback`: Enable verified customer reviews

## Technical Implementation

- **Language**: Clarity smart contracts on Stacks blockchain
- **Framework**: Clarinet development environment
- **Total Lines**: 530+ lines of production Clarity code
- **Contract Validation**: All contracts pass `clarinet check`
- **Data Structures**: Efficient use of maps for scalable customer, merchant, and transaction tracking
- **Security**: Input validation, authorization checks, and fraud detection mechanisms

## Benefits

**For Customers:**
- Earn points at any participating local business
- Redeem rewards across the entire coalition
- Access tiered benefits based on loyalty
- Support local economy with spending visibility

**For Merchants:**
- Affordable loyalty program (no enterprise costs)
- Customer analytics and insights
- Cross-promotion opportunities with peers
- Increased foot traffic from coalition membership
- Shared marketing resources

**For Communities:**
- Money retained locally vs. chain store leakage
- Stronger business-to-business relationships
- Community event coordination
- Economic impact transparency

## Testing

Contracts validated with:
```bash
clarinet check
```

Result: ✔ 2 contracts checked (9 informational warnings about untrusted input, expected for public functions)

## Next Steps

- Write comprehensive unit tests using Vitest
- Deploy to testnet for integration testing
- Build frontend interface for customer and merchant interactions
- Integrate with payment processing systems
- Develop mobile application for rewards wallet

---

This implementation provides a solid foundation for a decentralized, transparent, and equitable loyalty program that empowers local businesses to compete with large chains while fostering community economic growth.
