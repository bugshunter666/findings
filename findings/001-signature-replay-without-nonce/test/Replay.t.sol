// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {VaultFragments} from "../src/VaultFragments.sol";
import {VaultFragmentsFixed} from "../src/VaultFragmentsFixed.sol";

/// @notice Two tests, one per contract: the flawed model must be replayable and
/// the fixed one must not be.
///
/// The replay is the whole finding. The owner signs "write fragment 1 with
/// payload v1"; later the owner writes v2 with a fresh signature; the attacker
/// replays the first signature and the fragment goes back to v1, with the store
/// reporting the attacker's write as authorised by the owner.
contract Replay is Test {
    uint256 internal constant OWNER_KEY = 0xA11CE;
    address internal owner;
    address internal attacker;

    function setUp() public {
        owner = vm.addr(OWNER_KEY);
        attacker = makeAddr("attacker");
    }

    function _sig(bytes32 digest) internal view returns (bytes memory) {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(OWNER_KEY, keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", digest)));
        return abi.encodePacked(r, s, v);
    }

    /// The flaw: an old signature still writes.
    function test_oldSignatureRollsTheFragmentBack() public {
        VaultFragments store = new VaultFragments();
        bytes32 id = keccak256("fragment-1");
        bytes32 v1 = keccak256("payload v1");
        bytes32 v2 = keccak256("payload v2");

        // The owner authorises version 1, then version 2.
        bytes memory sigV1 = _sig(keccak256(abi.encodePacked(id, v1, owner, uint256(1))));
        store.writeFragment(id, v1, owner, 1, sigV1);
        bytes memory sigV2 = _sig(keccak256(abi.encodePacked(id, v2, owner, uint256(2))));
        store.writeFragment(id, v2, owner, 2, sigV2);

        (bytes32 before,) = _payloadOf(store, id);
        assertEq(before, v2, "setup: fragment should hold v2");

        // The attacker replays the first signature. No nonce, so it is still valid.
        vm.prank(attacker);
        store.writeFragment(id, v1, owner, 1, sigV1);

        (bytes32 afterRollback, address reportedOwner) = _payloadOf(store, id);
        assertEq(afterRollback, v1, "replay did not roll the fragment back");
        assertEq(reportedOwner, owner, "the store reports the owner as the author of the attacker's write");
    }

    /// The fix: the same replay fails, because the nonce has moved.
    function test_fixedStoreRejectsTheReplay() public {
        VaultFragmentsFixed store = new VaultFragmentsFixed();
        bytes32 id = keccak256("fragment-1");
        bytes32 v1 = keccak256("payload v1");
        bytes32 v2 = keccak256("payload v2");
        uint256 deadline = block.timestamp + 1 days;

        bytes memory sigV1 = _sig(_digestFixed(store, id, v1, 1, 0, deadline));
        store.writeFragment(id, v1, owner, 1, deadline, sigV1);
        bytes memory sigV2 = _sig(_digestFixed(store, id, v2, 2, 1, deadline));
        store.writeFragment(id, v2, owner, 2, deadline, sigV2);

        vm.prank(attacker);
        vm.expectRevert("bad signature");
        store.writeFragment(id, v1, owner, 1, deadline, sigV1);
    }

    function _digestFixed(
        VaultFragmentsFixed store,
        bytes32 id,
        bytes32 payloadHash,
        uint256 version,
        uint256 nonce,
        uint256 deadline
    ) internal view returns (bytes32) {
        return keccak256(abi.encode(store.DOMAIN_SEPARATOR(), id, payloadHash, owner, version, nonce, deadline));
    }

    function _payloadOf(VaultFragments store, bytes32 id) internal view returns (bytes32 payloadHash, address fragmentOwner) {
        (payloadHash, fragmentOwner,) = store.fragments(id);
    }
}
