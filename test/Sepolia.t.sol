// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PlaneSoundNFT as Sound} from "../src/PlaneSoundNFT.sol";
import {PlaneSoundBinder as Binder} from "../src/PlaneSoundBinder.sol";
import {MockPlaneArtNFT, MockPlaneLevelCascade} from "../src/mocks/SepoliaPlanes.sol";
import {SoundFixture} from "./SoundFixture.sol";

/// @dev Local deployment simulation only. These salts and addresses have no role in the live launch.
contract SepoliaTest is SoundFixture {
    function setUp() public override {
        vm.chainId(11155111);
        vm.deal(COMPOSER, MINT);
        vm.deal(PLAYER, 2 * BIND);
    }

    function testSepoliaCreate2AndBothSoundtracks() public {
        uint256 beforeDeploy = gasleft();
        sound = new Sound{salt: keccak256("sound")}();
        MockPlaneArtNFT art = new MockPlaneArtNFT{salt: keccak256("art")}();
        MockPlaneLevelCascade level = new MockPlaneLevelCascade{salt: keccak256("level")}();
        Binder binder = new Binder{salt: keccak256("binder")}(address(sound), address(art), address(level));
        emit log_named_uint("Local CREATE2 batch gas", beforeDeploy - gasleft());

        _check(address(sound), "sound", type(Sound).creationCode);
        _check(address(art), "art", type(MockPlaneArtNFT).creationCode);
        _check(address(level), "level", type(MockPlaneLevelCascade).creationCode);
        _check(
            address(binder),
            "binder",
            bytes.concat(type(Binder).creationCode, abi.encode(address(sound), address(art), address(level)))
        );
        assertEq(sound.treasury(), TREASURY);
        assertEq(binder.treasury(), TREASURY);

        uint256 soundId = _mint(_world(7));
        vm.prank(COMPOSER);
        sound.safeTransferFrom(COMPOSER, HOLDER, soundId);
        vm.startPrank(PLAYER);
        uint256 artId = art.mint();
        uint256 levelId = level.mint();
        binder.bindSound{value: BIND}(address(art), artId, soundId);
        binder.bindSound{value: BIND}(address(level), levelId, soundId);
        vm.stopPrank();
        assertEq(binder.boundSound(address(art), artId), soundId);
        assertEq(binder.boundSound(address(level), levelId), soundId);
        vm.prank(COMPOSER);
        binder.claimEarnings();
        vm.prank(HOLDER);
        binder.claimEarnings();
        vm.startPrank(TREASURY);
        binder.claimEarnings();
        sound.claimEarnings();
        vm.stopPrank();
        assertEq(COMPOSER.balance, 0.0002 ether);
        assertEq(HOLDER.balance, 0.0016 ether);
        assertEq(TREASURY.balance, 0.0052 ether);
        assertEq(address(binder).balance, 0);
        assertEq(address(sound).balance, 0);
    }

    function _check(address app, string memory label, bytes memory init) private view {
        assertLe(init.length, 49_152);
        assertEq(app, vm.computeCreate2Address(keccak256(bytes(label)), keccak256(init), address(this)));
        bytes memory code = app.code;
        assertGt(code.length, 0);
        assertLe(code.length, 24_576);
        bool active = true;
        for (uint256 pc; pc < code.length; ++pc) {
            uint8 op = uint8(code[pc]);
            if (op == 0x5b) active = true;
            if (op >= 0x60 && op <= 0x7f) pc += op - 0x5f;
            if (active && (op == 0xf2 || op == 0xf4 || op == 0xff)) revert("forbidden launch opcode");
            if (op == 0 || op == 0x56 || op == 0xf3 || op == 0xfd || op == 0xfe) active = false;
        }
    }
}
