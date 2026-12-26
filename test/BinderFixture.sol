// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PlaneSoundBinder} from "../src/PlaneSoundBinder.sol";
import {MockPlaneArtNFT, MockPlaneLevelCascade} from "../src/mocks/SepoliaPlanes.sol";
import {SoundFixture} from "./SoundFixture.sol";

abstract contract BinderFixture is SoundFixture {
    MockPlaneArtNFT internal art;
    MockPlaneLevelCascade internal level;
    PlaneSoundBinder internal binder;

    function setUp() public virtual override {
        super.setUp();
        art = new MockPlaneArtNFT();
        level = new MockPlaneLevelCascade();
        binder = new PlaneSoundBinder(address(sound), address(art), address(level));
        vm.startPrank(PLAYER);
        art.mint();
        level.mint();
        vm.stopPrank();
        _mint(_world(1));
    }

    function _bind(address collection, uint256 id) internal {
        vm.prank(PLAYER);
        binder.bindSound{value: BIND}(collection, 1, id);
    }

    function _claim(address account, uint256 expected) internal {
        assertEq(binder.pendingWithdrawals(account), expected);
        uint256 beforeBalance = account.balance;
        vm.prank(account);
        binder.claimEarnings();
        assertEq(account.balance - beforeBalance, expected);
        assertEq(binder.pendingWithdrawals(account), 0);
    }
}
