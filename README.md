# Authorization-Governed Vault System for Controlled Asset Withdrawals

## Overview

This project implements an **authorization-governed vault system** designed to enforce controlled and secure withdrawals of on-chain assets. The system intentionally separates **asset custody** from **permission validation**, reflecting real-world decentralized architectures used in production-grade Web3 protocols.

The solution consists of two smart contracts:

1. **SecureVault** – Holds funds and executes withdrawals  
2. **AuthorizationManager** – Validates and consumes off-chain generated authorizations  

The vault never performs cryptographic verification itself. All permission checks are delegated to the AuthorizationManager. Each authorization is valid for **exactly one withdrawal**, ensuring strong replay protection and deterministic state transitions.

The entire system is fully reproducible using Docker. Running `docker-compose up` initializes a local blockchain, deploys both contracts automatically, and logs deployed contract addresses.

---

## System Architecture

### SecureVault Contract

**Responsibilities**
- Accept deposits of native blockchain currency from any address  
- Hold pooled funds securely  
- Execute withdrawals only after authorization confirmation  
- Update internal accounting before transferring value  
- Emit events for deposits and withdrawals  

**Non-Responsibilities**
- Does not verify cryptographic signatures  
- Does not track authorization usage  
- Does not make trust assumptions about callers  

The vault is intentionally kept simple and relies exclusively on the AuthorizationManager for permission validation.

---

### AuthorizationManager Contract

**Responsibilities**
- Verify off-chain generated withdrawal permissions  
- Validate cryptographic signatures  
- Bind authorizations to strict contextual parameters  
- Enforce single-use authorization consumption  
- Emit events when authorizations are consumed  

**Authorization Binding**
Each authorization is bound to:
- A specific vault instance  
- A specific blockchain network (chain ID)  
- A specific recipient address  
- A specific withdrawal amount  
- A unique nonce  

Once an authorization is consumed, it cannot be reused.

---

## Authorization Flow

1. An off-chain authority constructs a deterministic message containing:
   - Vault address  
   - Recipient address  
   - Withdrawal amount  
   - Unique nonce  
   - Chain ID  

2. The message is signed using a trusted private key.

3. The signed authorization is submitted to the SecureVault `withdraw` function.

4. SecureVault forwards the authorization data to AuthorizationManager.

5. AuthorizationManager:
   - Reconstructs the message hash  
   - Verifies the signature  
   - Ensures the authorization has not been used  
   - Marks the authorization as consumed  
   - Emits an `AuthorizationConsumed` event  

6. SecureVault:
   - Updates internal accounting  
   - Transfers funds to the recipient  
   - Emits a `Withdrawal` event  

If any step fails, the transaction reverts.

---

## Security Guarantees and Invariants

- Authorizations are single-use and replay-protected  
- Withdrawals are bound to a specific vault and chain  
- Unauthorized callers cannot influence fund movement  
- State updates occur before value transfers  
- Vault balance can never become negative  
- Initialization logic cannot be executed more than once  
- Cross-contract calls cannot produce duplicated effects  

---

## Observability

The system emits events for all critical actions:
- `Deposit` – emitted when funds are deposited  
- `AuthorizationConsumed` – emitted when an authorization is used  
- `Withdrawal` – emitted when funds are withdrawn  

These events provide a complete on-chain audit trail.

---

## Repository Structure

```
/
├── contracts/
│   ├── SecureVault.sol
│   └── AuthorizationManager.sol
├── scripts/
│   └── deploy.js
├── docker/
│   ├── Dockerfile
│   └── entrypoint.sh
├── test/system.spec.cjs
├── docker-compose.yml
├── hardhat.config.js
├── package.json
└── README.md
```

---

## Local Deployment (Docker)

### Prerequisites
- Docker  
- Docker Compose  

### Run the System

```bash
docker-compose up --build
```

This command will:
- Start a local Hardhat blockchain  
- Compile all smart contracts  
- Deploy AuthorizationManager  
- Deploy SecureVault with AuthorizationManager address  
- Expose an RPC endpoint at `http://localhost:8545`  
- Print deployed contract addresses to logs  

---

## Deployment Output Example

```
AuthorizationManager deployed to: 0x...
SecureVault deployed to: 0x...
```

---

## Assumptions and Limitations

- A single trusted off-chain signer is assumed  
- The system uses native blockchain currency only  
- No frontend is included  
- The system is intended for demonstration and evaluation purposes  

---

## Conclusion

This project demonstrates a secure, authorization-driven approach to asset withdrawals using a multi-contract architecture. By separating custody from authorization and enforcing strict single-use permissions, the system preserves critical invariants and behaves deterministically even under adversarial execution scenarios.

The implementation reflects real-world patterns used in decentralized custody, treasury management, and governance systems.
