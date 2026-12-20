# 001 — a signed write with no nonce can be replayed

| | |
|---|---|
| Target | VaultKeepR public repository (`vaultkeepr-public`) |
| Class | Signature replay: the signed digest binds the payload but not the moment |
| Impact | An older signature can roll a fragment back to a previous payload |
| Status | Reported publicly, acknowledged by the maintainer, fix described in the issue |
| Report | https://github.com/VaultKeepR/vaultkeepr-public/issues/117 |

## What was wrong

A fragment write was authorised by a signature over the fragment id, the payload
hash and the owner. That digest carries no nonce, no deadline, no chain id and no
contract address. A signature the owner produced once therefore stays valid
forever: anyone who has seen it can submit it again and the store accepts the
write as the owner's.

The consequence is a rollback. The owner writes payload v1, later writes v2, and
an attacker replays the v1 signature. The fragment returns to v1 and the store
reports the write as authorised by the owner, which is true in the narrow sense
and misleading in every useful one.

## The model in this directory

`src/VaultFragments.sol` is not the target's code. It is the smallest contract
that has the same flaw, written so the bug can be demonstrated and the fix can be
tested without pointing anything at a live system.

`test/Replay.t.sol` runs two tests:

- `test_oldSignatureRollsTheFragmentBack` — owner signs v1, owner signs v2,
  attacker replays the v1 signature, fragment goes back to v1.
- `test_fixedStoreRejectsTheReplay` — the same sequence against
  `src/VaultFragmentsFixed.sol`, where the digest binds a nonce, a deadline, the
  chain id and the contract address; the replay reverts.

```bash
forge test -vv
```

## The fix

Bind the signature to the moment, the chain and the deployment, and consume a
nonce:

```solidity
bytes32 digest = keccak256(
    abi.encode(DOMAIN_SEPARATOR, id, payloadHash, owner, version, nonces[owner]++, deadline)
);
```

`DOMAIN_SEPARATOR` covers `block.chainid` and `address(this)`. The nonce makes
each signature single-use, the deadline bounds it in time, and the domain stops
it being replayed on another chain or against another deployment of the same
code.

## Why this is public

The report was filed publicly, the maintainer answered in the same issue and
described the nonce fix they made. Nothing here is a disclosure of an open
problem: it is the write-up and the reproduction, published after the report.
