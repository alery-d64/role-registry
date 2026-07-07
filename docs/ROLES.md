# Role layout

Each account has one `uint256` bitmap. Role `n` is bit `n`, so 256 independent flags fit in one storage slot.

## Numbering

- Role 0 -> `0x01`
- Role 1 -> `0x02`
- Role 2 -> `0x04`
- Role 255 -> the highest bit

Use small numbers for hot paths if you plan to read `roleBits` directly.

## Write rules

- `grant(role, account)` sets one bit.
- `revoke(role, account)` clears one bit.
- `grantMany` and `revokeMany` accept at most 32 roles per call.
- A repeated grant or revoke is a no-op and emits no event.
- Zero addresses are rejected on writes.
- Role indexes above 255 revert with `RoleOutOfBounds`.

## Read helpers

- `hasRole` checks one bit.
- `roleBits` returns the raw bitmap.
- `roleCount` counts set bits.
- `grantedRoles` scans 0..255 and returns held indexes.

## Admin flow

1. Current admin calls `beginAdminTransfer(next)`.
2. `next` calls `acceptAdmin()`.
3. Current admin can call `cancelAdminTransfer()` before acceptance.

Admin transfer does not move role bits. The new admin simply controls future grants and revokes.
