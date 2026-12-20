// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @notice A deliberately flawed model of a signed fragment store.
///
/// This is not anyone's deployed code. It is the smallest contract that shows
/// the class of bug in finding 001: a signature that authorises "set fragment X
/// to payload P for owner O" and binds nothing else. Because it carries no
/// nonce and no deadline, a signature the owner produced once stays valid
/// forever, so anyone who has seen it can replay it and roll the fragment back
/// to an older payload.
contract VaultFragments {
    struct Fragment {
        bytes32 payloadHash;
        address owner;
        uint256 version;
    }

    mapping(bytes32 => Fragment) public fragments;

    event FragmentWritten(bytes32 indexed id, bytes32 payloadHash, address owner, uint256 version);

    function writeFragment(
        bytes32 id,
        bytes32 payloadHash,
        address owner,
        uint256 version,
        bytes calldata signature
    ) external {
        bytes32 digest = keccak256(abi.encodePacked(id, payloadHash, owner, version));
        require(_recover(digest, signature) == owner, "bad signature");
        fragments[id] = Fragment({payloadHash: payloadHash, owner: owner, version: version});
        emit FragmentWritten(id, payloadHash, owner, version);
    }

    function _recover(bytes32 digest, bytes calldata signature) internal pure returns (address) {
        require(signature.length == 65, "signature length");
        bytes32 r = bytes32(signature[0:32]);
        bytes32 s = bytes32(signature[32:64]);
        uint8 v = uint8(signature[64]);
        return ecrecover(keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", digest)), v, r, s);
    }
}
