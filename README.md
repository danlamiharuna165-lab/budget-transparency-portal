
A blockchain-based system for tracking government expenditures with immutable records, providing full transparency and accountability for public spending.

## Overview

The Budget Transparency Portal is a decentralized smart contract solution that records every government expenditure on the blockchain. This system ensures that all public funds are tracked transparently, allowing citizens and auditors to verify how tax dollars are being spent.

## Core Features

- **Expenditure Recording**: Log every government transaction with complete details
- **Department Management**: Register and manage government departments
- **Budget Allocation**: Set and track budget limits for each department
- **Spending Verification**: Real-time tracking of departmental spending against allocated budgets
- **Audit Trail**: Immutable records of all financial transactions
- **Role-Based Access**: Admin controls for authorized government officials
- **Public Transparency**: Read-only access for citizens to view all expenditures
- **Fiscal Period Management**: Track spending across different fiscal years/quarters

## Smart Contract Features

### Administrative Functions
- Register new government departments
- Authorize department officials
- Set and adjust department budgets
- Approve high-value expenditures
- Lock/unlock expenditure recording

### Department Functions
- Record new expenditures
- View department spending history
- Check remaining budget allocation
- Submit expenditure reports

### Public Functions
- Query expenditure details
- View department budgets and spending
- Access complete transaction history
- Verify expenditure authenticity

## Data Tracked

Each expenditure record includes:
- Unique transaction ID
- Department identifier
- Amount spent
- Vendor/recipient information
- Purpose and category
- Date and block height
- Approval status
- Supporting documentation references

## Use Cases

1. **Citizen Oversight**: Anyone can verify how public funds are being used
2. **Anti-Corruption**: Immutable records prevent tampering with financial data
3. **Budget Compliance**: Automated tracking ensures departments stay within budgets
4. **Audit Support**: Simplified auditing process with complete transaction history
5. **Policy Analysis**: Data-driven insights for better budget allocation decisions

## Technical Details

- Written in Clarity smart contract language
- Deployed on Stacks blockchain
- No external dependencies or trait implementations
- Gas-optimized for efficient on-chain storage

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

Deploy to testnet or mainnet using Clarinet deployment tools.

## Security Considerations

- Only authorized administrators can register departments
- Department officials must be pre-approved to record expenditures
- Budget overruns trigger automatic alerts
- All operations are logged immutably on-chain

## License

MIT License
