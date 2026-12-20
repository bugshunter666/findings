// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @notice The same store with the four bindings that stop the replay: a nonce,
/// a deadline, the chain id and this contract's address.
///
/// The fix is in the digest, not in the storage: a signature that names all four
/// cannot be reused on another day, on another chain, against another
/// deployment, or after the owner has already used that nonce once.
contract VaultFragmentsFixed {
    struct Fragment {
        bytes32 payloadHash;
        address owner;
        uint256 version;
    }

    mapping(bytes32 => Fragment) public fragments;
    mapping(address => uint256) public nonces;

    bytes32 public immutable DOMAIN_SEPARATOR;

    event FragmentWritten(bytes32 indexed id, bytes32 payloadHash, address owner, uint256 version);

    constructor() {
        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256("VaultFragmentsFixed(uint256 chainId,address verifyingContract)"),
                block.chainid,
                address(this)
            )
        );
    }

    function writeFragment(
        bytes32 id,
        bytes32 payloadHash,
        address owner,
        uint256 version,
        uint256 deadline,
        bytes calldata signature
    ) external {
        require(block.timestamp <= deadline, "expired");
        uint256 nonce = nonces[owner]++;
        bytes32 digest = keccak256(
            abi.encode(DOMAIN_SEPARATOR, id, payloadHash, owner, version, nonce, deadline)
        );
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
