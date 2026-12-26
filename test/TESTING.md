# Independent test additions

These tests supplement the accepted implementation and its original 37 tests. They use the existing vendored dependencies, require no RPC or FFI, and change only `test/`. The reference specification was fetched and verified against SHA-256 `14b857ed90000e3b154aeaeb1cf56dc500cafc2f6470ab36efda31bd82d6917d`.

| Suite | Coverage |
| --- | --- |
| `RecipeProperties.t.sol` | Every stored field round-trips; changing individual fields, layer order, or melody order changes recipe identity; duplicate claims remain rejected after transfers; invalid layers at arbitrary positions roll back; incorrect mint fees and all 256 name bytes are checked. Fuzz properties use 512 runs. |
| `MetadataProperties.t.sol` | 128 generated recipes decoded field by field from JSON, including signed melodies and optional bundle data. Playback decimals are parsed back into original integers. SVG is independently Base64-decoded, with twelve positions per ring and the correct total pulse count. Boundary examples cover small negative fractions, maximum input sizes, and a four-million-gas view budget. |
| `AdversarialFlows.t.sol` | Cross-contract callback atomicity, reentry into mint/claim/bind/clear, rejected safe-transfer rollback, all five ways holder/creator/treasury can coincide, and 512 incorrect binding-fee cases that must preserve an existing binding. |
| `WalletGas.t.sol` | Uses the supplied, unmodified `properties/WalletGas.sol` helper to compare return data and events at the lowest successful gas limit versus gas to spare. Covers mint, both safe-transfer overloads, bind/rebind/clear, and both withdrawal ledgers with EOAs and storage-writing recipients. Each restored scenario also checks the actual successful state transition. |
| `invariant/SoundWorldInvariant.t.sol` | 256 sequences of 64 random actions across both ledgers and collections, with six actors including the specified treasury and a recipient that can reject ETH. Every sequence ends by withdrawing all outstanding credits. A deterministic scenario exercises every handler and shows fresh fees can accrue after a full drain. |

The five invariant-discovery passes were applied directly to the code, without subagents:

| Pass | Specification-backed property and source | Enforcement |
| --- | --- | --- |
| Conservation | Primary fees belong to the treasury (`PlaneSoundNFT.sol:62`); binding fees conserve the exact 80/10/10 split (`PlaneSoundBinder.sol:48`); a claim pays its cleared credit (`PullPayments.sol:17`). | Independent per-actor credits, lifetime earnings, actual withdrawal balance deltas, and total inflows/outflows. Each contract balance equals modeled liabilities plus separately tracked forced ETH. |
| State transitions | Only the current plane owner can bind or clear; approvals do not grant editing rights (`PlaneSoundBinder.sol:78`). Binding follows a transferred plane. | Model tracks each collection/token pair and its owner. Random transfers, successful binds, clears, duplicate mints, incorrect fees, and unauthorized approved callers cannot silently change other state. |
| Round trips and rounding | Minted structs and metadata preserve the schema, and royalties equal `salePrice / 50` (`PlaneSoundNFT.sol:97`, `SoundMetadata.sol:14`, `PlaneSoundNFT.sol:107`). | Stored bytes/commitments, independent JSON and decimal decoding, and immutable creator/royalty checks after transfers. The binding fee is fixed and divisible by 10,000; arbitrary payment amounts are rejected rather than used as fictitious dust cases. |
| Adversarial value flow | Pull payments and CEI isolate recipient refusal; mint receiver rejection must revert the entire transaction (`PullPayments.sol:17`, `PlaneSoundNFT.sol:76`). | Random failed/retried claims, callback reentry attempts, full creditor exit after each sequence, and a mint hook whose subsequent refusal rolls back a nested bind and transfer. |
| ERC-721 properties | Each token has one owner; total supply equals the sum of owner balances; transfer preserves creator and recipe (`PlaneSoundNFT.sol:68`). | Model maintains expected owners/balances, creators and recipe hashes separately from implementation getters; approved transfers must clear per-token approval. |

The invariant runner targets only ten explicit handler selectors. Unexpected successes, unexpected revert data, or unexpected failures set a sticky `actionFailure` flag checked by the invariant. They cannot be hidden by Foundry's default `fail_on_revert = false`. Counters and a deterministic handler test make action coverage inspectable. The receiver separately records any CEI or reentrancy violation.

The sequence model caps its bookkeeping at 64 minted sounds and starts with six sound tokens and six planes in each collection. Edition 10,000 remains covered by the original `testSupplyBoundary`, which positions the supply counter at 9,999 before exercising the last successful and first rejected mint. This suite does not claim to execute 10,000 real mints. Forced-ETH donations use a disposable test-only constructor; this is not application code or a withdrawal entitlement.

The wallet-gas helper compares return data and events and restores the snapshot; separate assertions check the subsequent successful state. Production gas-sensitive paths are the failed ETH call in `PullPayments.claimEarnings` and the inherited ERC-721 receiver-hook handling used by mint and safe transfer. Neither application has a separate `gasleft()` gate or fixed-gas call.

Run the complete suite with the verifier's seed. These output paths keep generated files in disposable scratch space without editing project configuration:

```sh
FOUNDRY_OUT=test/scratch/out FOUNDRY_CACHE_PATH=test/scratch/cache forge build
FOUNDRY_OUT=test/scratch/out FOUNDRY_CACHE_PATH=test/scratch/cache \
  FOUNDRY_FUZZ_SEED=0xda77270d041edad9d0e2dea316f67419122b5debf05559ba72488fe119bd143f forge test
```

Tests are local deployment rehearsals. They do not broadcast transactions, attest a live Sepolia deployment, or verify an external player or IPFS bundle. No implementation defect was reproduced by these additions.
