# role-registry

Role flags in one mapping. The admin grants or revokes bits; consumers read a bitmap instead of juggling separate mappings.

## Behavior
- `grant(role, account)` sets bit `role` for `account`.
- `revoke(role, account)` clears the same bit.
- `grantMany` and `revokeMany` cap batches at 32 roles.
- Role indexes run from 0 to 255. Anything else reverts.
- Zero addresses are rejected on writes.
- Repeated grants or revokes are no-ops and emit no event.
- Admin transfer is two-step: begin, then accept.

## Usage
```solidity
RoleRegistry registry = new RoleRegistry(msg.sender);
registry.grant(2, alice);
registry.grantMany(roles, bob);

bool canPublish = registry.hasRole(2, alice);
uint256 flags = registry.roleBits(alice);
uint256[] memory held = registry.grantedRoles(alice);
```

## Read helpers
- `hasRole` returns one bit.
- `roleBits` returns the raw bitmap.
- `roleCount` uses a popcount loop.
- `grantedRoles` scans all 256 positions for indexers.

## Caveats
- The contract does not define role meanings; callers own that policy.
- View helpers scan up to 256 bits, so keep off-chain calls bounded.
- No upgrade path or role expiry. Deploy a new registry if policy changes.

## Build and checks
```sh
solc --bin --abi RoleRegistry.sol
bash tools/compile.sh
```
