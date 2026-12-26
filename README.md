# Tiled Planes Sound World

Foundry project for the Sepolia contracts-only launch. [PlaneSoundNFT](src/PlaneSoundNFT.sol) mints permanent, unique sound recipes. [PlaneSoundBinder](src/PlaneSoundBinder.sol) lets a plane's current owner select the soundtrack. The two [testnet collections](src/mocks/SepoliaPlanes.sol) supply real ERC-721 ownership and transfers for the Sepolia exercise.

The [pinned specification](https://pds.ein.place/drop/launch-20261223/plane-sound-nft-spec.md) matched SHA-256 `14b857ed90000e3b154aeaeb1cf56dc500cafc2f6470ab36efda31bd82d6917d`. See [review and gas measurements](REVIEW.md) for what was exercised and the remaining release steps.

## Reproduce locally

Use Foundry with solc 0.8.26 installed. The root profile targets Cancun with the IR pipeline, 200 optimizer runs and no bytecode metadata hash. Sources and licenses are ordinary files under `lib/`. Tests need no RPC, keys, FFI, or filesystem grants.

```sh
forge build
forge fmt --check
FOUNDRY_FUZZ_SEED=0xda77270d041edad9d0e2dea316f67419122b5debf05559ba72488fe119bd143f forge test
forge test --match-test 'test(Gas|Sepolia)' -vv
forge test --gas-report
```

The vendored sources are the import closures of the application and `forge-std/Test.sol`.

| Dependency | Upstream archive | Archive SHA-256 |
| --- | --- | --- |
| OpenZeppelin Contracts 5.4.0 | [npm](https://registry.npmjs.org/@openzeppelin/contracts/-/contracts-5.4.0.tgz) · [MIT](lib/openzeppelin-contracts/LICENSE) | `4e4d51f18935b32f0c877bf666ac37f5e5a98e75f03e7a77eb7569f84701f680` |
| forge-std v1.9.7 | [release](https://codeload.github.com/foundry-rs/forge-std/tar.gz/refs/tags/v1.9.7) · [MIT](lib/forge-std/LICENSE-MIT) or [Apache-2.0](lib/forge-std/LICENSE-APACHE) | `45157353ab49eab01d294565866731e599b32401757229689ee459aa26b7ee94` |

## Sepolia deployment

Target chain ID **11155111**. The immutable treasury in both ledgers is **0x293a101C65A367263141E0F354f1c6fCD190CEf3**. The factory has no privileges. All constructor calls send zero ETH. Supply these entries in order to the separate IdentityMD manifest and deployment stages.

| Order | Solidity contract | Constructor arguments in order |
| --- | --- | --- |
| 1 | `PlaneSoundNFT` | None |
| 2 | `MockPlaneArtNFT` | None |
| 3 | `MockPlaneLevelCascade` | None |
| 4 | `PlaneSoundBinder` | `$contract:PlaneSoundNFT`, `$contract:MockPlaneArtNFT`, `$contract:MockPlaneLevelCascade` |

The binder takes three distinct, nonzero addresses. Constructors make no calls to dependencies. Verify the deployment references before release because they cannot be corrected in place. The mocks allow anyone to mint to themselves with `mint()` for free. They are for Sepolia testing only. Live Ethereum collections require a separate deployment with explicit mainnet authorization.

[Sepolia.t.sol](test/Sepolia.t.sol) rehearses the batch locally with CREATE2 and test-only salts. The approved launch service supplies the actual factory, salts, attestation, explorer verification and confirmed addresses. No transaction was broadcast from this project.

## After launch

1. The deployer checks the receipt and deployed code for all four addresses, then verifies each source with the pinned compiler settings. Confirm both `treasury()` values and compare the binder's `soundNFT()`, `planeArtNFT()` and `planeLevelCascade()` against that receipt. There are no setters, initialization calls, admin roles or upgrade paths.
2. On Sepolia, a composer preflights `recipeHash(input)` and `recipeClaimed(hash)`, mints once, then checks `SoundWorldMinted`, `soundWorld(id)`, `creatorOf(id)`, `tokenURI(id)` and `royaltyInfo(id, salePrice)`. The mint permanently consumes an edition. A transfer to a separate holder lets the team check all three binding recipients.
3. A tester mints a mock plane from each collection. Bind the sound to each plane, verify the events and `boundSound`, transfer one plane and confirm only its new owner can clear or replace the binding. Check the three credits and claim them from the payee accounts. The treasury claims separately on the NFT and binder.
4. Studios should use confirmed contract addresses, index `SoundBound` and `SoundCleared`, and read `boundSound(collection, planeId)` for current state. Bundle publishers maintain IPFS availability. Treat player HTML as untrusted, sandbox it and verify any supplied archive commitment independently.

## Minting and identity

`mintSoundWorld(SoundWorldInput)` requires exactly **0.005 ETH** and safely mints to the caller. IDs are 1 through 10,000. The collection name is **Tiled Planes Sound World** and the symbol is **PLNSND**. A smart contract minter must implement the ERC-721 receiver hook. One full mint fee accrues to the treasury.

Identity is `keccak256(abi.encode(input))` of **one tuple**, in the declaration order in [PlaneSoundNFT.sol](src/PlaneSoundNFT.sol). Every accepted input already has its canonical typed representation. Case, spaces, epoch, both bundle fields, layer order, flags and every signed scale degree count. The caller and token ID are excluded. The first successful mint claims that exact hash forever. Preflight cannot reserve a recipe against another transaction.

This ABI test vector matches the single-layer JSON fixture in [Metadata.t.sol](test/Metadata.t.sol). The encoded tuple omits the function selector.

```sh
cast abi-encode 'recipeHash((string,uint8,int16,uint16,bool,uint32,bytes32,string,(uint8,uint16,int16,int8,int16,uint8,int8,uint8,uint16,bool,bool,int8[])[]))' \
  '("Tile & Tide",2,-117,1005,true,7,0x0000000000000000000000000000000000000000000000000000000000000000,"",[(0,305,-5,-2,31,3,-1,0,108,true,false,[-128,0,127])])' | cast keccak
```

Expected hash is `0xce501d8d07c1e94371496263614a93fd1d251a530fec6f9c1d171c3d0879015b`. The zero hash and empty CID in this example denote the specified on-chain-only mode.

## Metadata and playback conventions

The URI starts with `data:application/json;utf8,`. Parse the remainder as JSON. Only the SVG image is Base64 encoded. Each layer has a concentric track with twelve positions, starting at the top. An unrotated step `i` hits when `(i * pulses) % 12 < pulses`. Positive rotation shifts hits clockwise. Muted layers are dimmed. A direction describes playback, while the card shows the rotated pulse pattern.

The spec defines the field table, enum order and units without a complete Melos JSON example. The exact serialization used here is covered by a literal fixture. `properties.sound_theme` contains `schema: "ein-sound-theme/1"`, the name, world fields, bundle fields and ordered layers. It includes `clock: "ein-clock/1"`, `beatSeconds: "10/27"` and `loopBeats: 12`. The base clock is scaled by the playback speed. Booleans and signed melodies are JSON primitives. The original integers accompany these playback numbers to keep the conversion lossless.

| Playback field | Calculation |
| --- | --- |
| `speed` | `speedBps / 1000` |
| `gain` | `gainBps / 10000` |
| `pan` | `panBps / 1000` |
| `durationBeats` | `durationCentiBeats / 100` |

The zero-based labels for `scale` are major, minor, pentatonic, whole and chromatic. For `voice` they are glass, bell, kalimba, marimba, musicbox, pad and knock. For `direction` they are forward, reverse, pingpong and orbit. `soundWorld(id)` returns the ABI tuple with numeric enum values.

A nonempty `bundleCid` adds `animation_url` equal to `ipfs://<bundleCid>/index.html`. The CID may use a lower- or uppercase base32 alphabet or base58btc, up to 96 bytes. The two optional bundle fields are independent. The chain checks character safety and length. It cannot confirm CID semantics, archive contents or player behavior.

[ERC-4906](https://eips.ethereum.org/EIPS/eip-4906) support uses interface ID `0x49064906` and both event declarations. Metadata is immutable, so minting and ordinary transfers generate no metadata updates. [ERC-2981](https://eips.ethereum.org/EIPS/eip-2981) quotes `salePrice / 50` to the original caller forever, with the specified treasury fallback for unknown IDs. Marketplaces handle royalty payment. Ordinary transfers incur no fee.

## Binding and withdrawals

Only the live `ownerOf(planeTokenId)` of an allowlisted plane may call `bindSound(collection, planeTokenId, soundTokenId)` or `clearSound(collection, planeTokenId)`. Approvals do not grant these rights. A binding follows the plane through a transfer. Zero denotes an unbound plane. Each bind or replacement, including a repeat, costs exactly **0.001 ETH**. Clearing an existing binding is a separate free operation and leaves past credits intact.

| Binder recipient at execution | Basis points | Wei per bind |
| --- | ---: | ---: |
| Sound holder | 8,000 | 800,000,000,000,000 |
| Original composer | 1,000 | 100,000,000,000,000 |
| Treasury | 1,000 plus any division remainder | 100,000,000,000,000 |

Each contract exposes its own `pendingWithdrawals(account)` and `claimEarnings()`. The credited account pulls its entire balance to itself. No party can redirect it. A reverting receiver keeps its credit and can retry. A contract payee must be able to call the claim function and receive ETH.
