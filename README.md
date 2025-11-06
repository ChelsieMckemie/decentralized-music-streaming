# Decentralized Music Streaming Platform

A blockchain-based music streaming platform that revolutionizes how artists receive payments for their work. This system provides transparent, fair compensation through direct micropayments based on actual streaming activity.

## Overview

The Decentralized Music Streaming Platform leverages blockchain technology to create a trustless, transparent ecosystem where artists are compensated fairly for every stream. Unlike traditional streaming platforms with opaque royalty systems, this platform provides real-time, verifiable payment distribution.

## Key Features

### Direct Artist Payments
- Micropayments sent directly to artists for each stream
- No intermediaries taking excessive cuts
- Real-time payment processing

### Stream Metering
- Accurate tracking of music streams
- Listening time monitoring
- Fraud prevention mechanisms
- Verifiable stream counts

### Transparent Royalty Distribution
- On-chain payment records
- Publicly auditable transactions
- Clear breakdown of per-stream earnings
- Fair compensation model

### Playlist Curation
- User-created playlists
- Community-driven discovery
- Artist promotion tools

## Smart Contract: Stream Meter

The `stream-meter` contract is the core component that handles:

- **Stream Tracking**: Records each music stream with timestamp and duration
- **Fraud Prevention**: Implements anti-manipulation measures to prevent fake streams
- **Royalty Calculation**: Computes per-stream payments based on listening time
- **History Management**: Maintains comprehensive listening history for users and artists
- **Payment Distribution**: Ensures artists receive their fair share immediately

## How It Works

1. **Registration**: Artists register their music on the platform
2. **Streaming**: Users stream music through the platform interface
3. **Metering**: The stream-meter contract records each stream
4. **Payment**: Micropayments are automatically sent to artists
5. **Verification**: All transactions are recorded on-chain for transparency

## Benefits

### For Artists
- Fair and immediate compensation
- Full transparency on earnings
- Direct relationship with listeners
- No hidden fees or charges

### For Listeners
- Support artists directly
- Transparent pricing
- Know exactly where your money goes
- Access to diverse music content

## Technical Architecture

The platform uses Clarity smart contracts on the Stacks blockchain to ensure:
- Immutability of stream records
- Transparent payment processing
- Decentralized operation
- Security and reliability

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions
- Node.js for testing

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd decentralized-music-streaming

# Install dependencies
npm install

# Run tests
clarinet test

# Check contracts
clarinet check
```

## Contract Usage

The stream-meter contract provides functions for:
- Registering artists and tracks
- Recording stream events
- Calculating royalties
- Querying listening history
- Managing payment distribution

## Security

- Anti-fraud mechanisms prevent stream manipulation
- Rate limiting prevents abuse
- Secure payment processing
- Auditable transaction history

## Future Enhancements

- Album and playlist NFTs
- Fan engagement features
- Subscription models
- Live streaming capabilities
- Cross-platform integration

## Contributing

Contributions are welcome! Please follow the standard pull request process and ensure all tests pass.

## License

This project is open source and available under the MIT License.

## Contact

For questions, suggestions, or collaboration opportunities, please open an issue on GitHub.
