// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";

/// @dev Public self-minting collections for the Sepolia rehearsal only.
abstract contract MockPlane is ERC721 {
    uint256 public totalSupply;

    function mint() external returns (uint256 tokenId) {
        tokenId = ++totalSupply;
        _safeMint(msg.sender, tokenId);
    }
}

contract MockPlaneArtNFT is MockPlane {
    constructor() ERC721("Sepolia Mock Plane Art", "MART") {}
}

contract MockPlaneLevelCascade is MockPlane {
    constructor() ERC721("Sepolia Mock Plane Level Cascade", "MLEVEL") {}
}
