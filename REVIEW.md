# Release review

This is the implementation author's review of the two contracts, shared withdrawal logic, metadata renderer, Sepolia mocks and tests. The independent contributor review, final manifest check and Sepolia broadcast remain with IdentityMD. No live contract address or explorer verification is asserted.

## Review results

| Area | Behavior checked | Evidence |
| --- | --- | --- |
| Mint and provenance | Exact payment, final supply slot, one claim per complete ABI tuple, immutable creator through transfers, royalty division up to maximum sale price | [NFT tests](test/PlaneSoundNFT.t.sol) and the independently encoded Cast vector in the README |
| Bounds | World and layer limits, ASCII injection cases, CID alphabets, final-layer failures, nested arrays with signed notes | [Validation tests](test/Validation.t.sol) |
| Ownership | Both allowlisted targets, missing IDs, unrelated collections, per-token approval, operator approval, plane transfer, replacement and clear | [Binder tests](test/PlaneSoundBinder.t.sol) |
| Conservation | Independent credits for coincident accounts, changing holders, claims between binds, no payee at address zero, no direct deposits | Sixteen operations per generated sequence, with the three shares calculated separately in the test model |
| Callbacks | A refused mint undoes the claim and treasury credit. A refused withdrawal retains the payee's credit. A callback sees zero outstanding credit and nested claims fail. Other accounts can still withdraw. | [Receiver tests](test/Receivers.t.sol) |
| Display | Literal JSON comparison, signed numbers, fixed-point playback, optional URL, escaped URI delimiters and XML text, all pulse counts and signed rotation | [Metadata tests](test/Metadata.t.sol) |
| Launch | Local chain ID 11155111, one CREATE2 batch, predicted addresses, code sizes, reachable opcode checks, mint, transfer, two bindings and payout | [Rehearsal](test/Sepolia.t.sol) |

The ABI surface has no owner, proxy, upgrade, pause, arbitrary payout, fee setter, burn or metadata editor. The treasury is a beneficiary only. Binding reads the three trusted collection addresses through view calls. The NFT commits the full recipe and fees before invoking the safe mint hook. A receiver may transfer its new token during this hook. The creator remains the minter.

Both ledgers use checks, effects and interactions with the OpenZeppelin reentrancy guard. The only ETH call pays the caller's prior credit after clearing it. Failure reverts the entire claim including its event. Holder and creator shares round down, and subtraction assigns the rest to the treasury. The specified fee divides evenly.

Two Foundry lint warnings were reviewed. The invalid-layer revert inside a loop intentionally rejects the whole bounded input, which has at most seven layers. The ETH-call warning points to the guard resetting its lock after the external call. The lock is already engaged at the call site and the credit has been cleared. The callback tests exercise these conditions.

## Local measurements

A fresh offline build used solc 0.8.26 with the committed profile. All 37 tests passed at the supplied seed, including a separate isolated run with 10,000 cases per fuzz test. The tests use no live accounts or network. A separate local data-URI decoder also parsed samples for one through seven layers and checked their SVG tag balance and rotated pulse positions.

| Application | Runtime bytes | Initcode bytes including arguments |
| --- | ---: | ---: |
| PlaneSoundNFT | 20,975 | 21,836 |
| MockPlaneArtNFT | 3,325 | 4,132 |
| MockPlaneLevelCascade | 3,325 | 4,134 |
| PlaneSoundBinder | 2,103 | 2,613 |

The binder's three address arguments add 96 bytes to its 2,517-byte creation code. The local four-contract deployment section consumed 6,301,608 gas. The actual factory and transaction overhead are outside this measurement.

| Operation | Measured gas | Method |
| --- | ---: | --- |
| Full seven-layer mint | 1,278,928 | Includes test caller encoding |
| Cold seven-layer `tokenURI` | 1,722,350 | Includes copying the 13,878-byte result to the caller |
| First bind with three separate payees | 143,034 | Includes test caller overhead |

The cold read uses seven 32-note melodies of `-128`, a 64-byte name requiring URI escapes, a 96-byte CID and inactive steps with longer SVG markup. It uses about 10.3% of the 16.77 million gas budget. The regression test caps this fixture at four million gas. Foundry's separate `--gas-report` measured a maximum of 1,712,512 gas inside `tokenURI`. These measurements describe the exercised inputs and compiler settings.

## Residual risks and release checks

- The first confirmed transaction for a public recipe wins. A copied pending recipe can be claimed first. The commitment proves exact input identity and the submitting account, without proving artistic authorship. Different names, epochs or bundle details can yield distinct recipes with identical audio.
- Withdrawals require a functioning payee. Losing control of a payee or using a permanently rejecting contract can strand its own earnings. ETH forced into a contract outside the payable entry points creates no claim and cannot be swept.
- The constructor does not query dependency code. The independent reviewer should compare all three manifest references and both treasury getters against the launch plan. Incorrect wiring requires redeployment. The open mock mints are unsuitable for production planes.
- The pinned field table is the reference for the JSON fixture. End-to-end compatibility with an external Melos player and the integrity and availability of any publisher's IPFS content remain external checks. Verify the player's interpretation of the clock, decimals and enums before advertising playback compatibility.
- The supply boundary test positions the counter at 9,999 before the final two attempts. The batch exercise uses local contracts with test salts. Slither, Mythril, the protected manifest-dependent checks, a live Sepolia exercise and explorer verification were not run here. The launch service and independent reviewer should complete their checks before release.
