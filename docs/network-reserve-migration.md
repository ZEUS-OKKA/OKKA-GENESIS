# Network reserve migration — design requirements (draft)

The current v0.4 candidate permanently locks 4,200,000,000 OKKA in its own balance by excluding the network reserve from release buckets. It has no upgrade or migration entry point. Do not deploy this candidate as the canonical mainnet token if migration is required.

## Required next revision
- Fixed 21 billion global economic supply; 4.2 billion reserved for network security rewards.
- No reserve release before independently verifiable OKKA Chain mainnet activation.
- Require six distinct council and all three treasury signatures, domain separation, nonce and expiry.
- Use a dedicated typed migration operation, never arbitrary calls or delegatecall.
- Bind migration authorization to destination chain identity, genesis hash, verified destination reward allocation and amount.
- Evaluate permanent source escrow with no withdrawal path and destination issuance capped by finalized source lock proofs. Source locked balances must not be counted as circulating supply. A mere signed claim or timestamp is not proof of chain activation.
- Destination consensus and proof verification design are undecided. Define finality, reorg handling, replay prevention, duplicate issuance prevention and failure recovery before implementation.
- No production migration or deployment until independent review and adversarial tests. Existing v0.4 CI tests do not cover migration.

## Required tests
Premature activation, false proofs, wrong chain/genesis, insufficient or duplicate signatures, replay, over-allocation, reorgs, repeated destination claims, permanent source lock, and cross-chain supply conservation.

Status: design draft only; no contract changes or deployment. The choice of consensus and cross-chain verification protocol remains open.
