// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RoleBits
/// @notice Bit helpers for a 256-bit role bitmap.
library RoleBits {
    /// @notice Thrown when a role index is outside 0..255.
    error RoleOutOfBounds(uint256 role);

    /// @notice Returns the single-bit mask for a role.
    function mask(uint256 role) internal pure returns (uint256) {
        if (role > 255) revert RoleOutOfBounds(role);
        return uint256(1) << role;
    }

    /// @notice Adds a role bit to a bitmap.
    function add(uint256 bits, uint256 role) internal pure returns (uint256) {
        return bits | mask(role);
    }

    /// @notice Removes a role bit from a bitmap.
    function remove(uint256 bits, uint256 role) internal pure returns (uint256) {
        return bits & ~mask(role);
    }

    /// @notice Returns true when a bitmap contains a role bit.
    function contains(uint256 bits, uint256 role) internal pure returns (bool) {
        return (bits & mask(role)) != 0;
    }

    /// @notice Counts set bits in a bitmap.
    function count(uint256 bits) internal pure returns (uint256 total) {
        while (bits != 0) {
            bits &= bits - 1;
            unchecked {
                ++total;
            }
        }
    }
}

/// @title Role Registry
/// @notice Admin-gated role flags with grant, revoke, batch, and view helpers.
contract RoleRegistry {
    using RoleBits for uint256;

    /// @notice Maximum number of roles accepted by batch helpers.
    uint256 public constant MAX_BATCH = 32;

    /// @notice Current admin allowed to grant and revoke roles.
    address public admin;

    /// @notice Address that may accept the admin role.
    address public pendingAdmin;

    /// @dev One bitmap per account. Bit position equals role index.
    mapping(address => uint256) private _roleBits;

    /// @notice Thrown when a non-admin calls an admin-only function.
    error NotAdmin(address caller);

    /// @notice Thrown when a non-pending admin tries to accept admin.
    error NotPendingAdmin(address caller);

    /// @notice Thrown when a zero address is supplied where one is required.
    error ZeroAddress();

    /// @notice Thrown when a batch exceeds MAX_BATCH.
    error BatchTooLarge(uint256 size);

    /// @notice Thrown when admin transfer target equals current admin.
    error AdminTransferToSelf();

    /// @notice Thrown when no admin transfer is pending.
    error NoPendingAdmin();

    /// @notice Emitted when a role bit is granted.
    event RoleGranted(uint256 indexed role, address indexed account, address indexed operator);

    /// @notice Emitted when a role bit is revoked.
    event RoleRevoked(uint256 indexed role, address indexed account, address indexed operator);

    /// @notice Emitted when an admin transfer starts.
    event AdminTransferStarted(address indexed currentAdmin, address indexed pendingAdmin);

    /// @notice Emitted when an admin transfer is accepted.
    event AdminTransferred(address indexed previousAdmin, address indexed newAdmin);

    /// @notice Emitted when an admin transfer is cancelled.
    event AdminTransferCancelled(address indexed currentAdmin, address indexed pendingAdmin);

    /// @notice Sets the first admin.
    /// @param initialAdmin Address that receives admin rights.
    constructor(address initialAdmin) {
        if (initialAdmin == address(0)) revert ZeroAddress();
        admin = initialAdmin;
        emit AdminTransferred(address(0), initialAdmin);
    }

    /// @notice Restricts a function to the current admin.
    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin(msg.sender);
        _;
    }

    /// @notice Grants one role bit to an account.
    /// @param role Role index in 0..255.
    /// @param account Account receiving the role.
    function grant(uint256 role, address account) external onlyAdmin {
        _grant(role, account);
    }

    /// @notice Revokes one role bit from an account.
    /// @param role Role index in 0..255.
    /// @param account Account losing the role.
    function revoke(uint256 role, address account) external onlyAdmin {
        _revoke(role, account);
    }

    /// @notice Grants several role bits to one account.
    /// @param roles Role indexes in 0..255.
    /// @param account Account receiving the roles.
    function grantMany(uint256[] calldata roles, address account) external onlyAdmin {
        uint256 size = roles.length;
        if (size > MAX_BATCH) revert BatchTooLarge(size);
        if (account == address(0)) revert ZeroAddress();
        for (uint256 i = 0; i < size; ) {
            _grant(roles[i], account);
            unchecked {
                ++i;
            }
        }
    }

    /// @notice Revokes several role bits from one account.
    /// @param roles Role indexes in 0..255.
    /// @param account Account losing the roles.
    function revokeMany(uint256[] calldata roles, address account) external onlyAdmin {
        uint256 size = roles.length;
        if (size > MAX_BATCH) revert BatchTooLarge(size);
        if (account == address(0)) revert ZeroAddress();
        for (uint256 i = 0; i < size; ) {
            _revoke(roles[i], account);
            unchecked {
                ++i;
            }
        }
    }

    /// @notice Returns true when an account holds a role.
    /// @param role Role index in 0..255.
    /// @param account Account to query.
    function hasRole(uint256 role, address account) external view returns (bool) {
        if (account == address(0)) return false;
        return _roleBits[account].contains(role);
    }

    /// @notice Returns the raw role bitmap for an account.
    /// @param account Account to query.
    function roleBits(address account) external view returns (uint256) {
        return _roleBits[account];
    }

    /// @notice Counts roles held by an account.
    /// @param account Account to query.
    function roleCount(address account) external view returns (uint256) {
        return _roleBits[account].count();
    }

    /// @notice Lists every role held by an account.
    /// @param account Account to query.
    /// @return roles Role indexes in ascending order.
    function grantedRoles(address account) external view returns (uint256[] memory roles) {
        uint256 bits = _roleBits[account];
        uint256 total = bits.count();
        roles = new uint256[](total);
        uint256 cursor;
        for (uint256 role = 0; role <= 255; ) {
            if ((bits & (uint256(1) << role)) != 0) {
                roles[cursor] = role;
                unchecked {
                    ++cursor;
                }
            }
            unchecked {
                ++role;
            }
        }
    }

    /// @notice Starts a two-step admin transfer.
    /// @param nextAdmin Address that can accept admin.
    function beginAdminTransfer(address nextAdmin) external onlyAdmin {
        if (nextAdmin == address(0)) revert ZeroAddress();
        if (nextAdmin == admin) revert AdminTransferToSelf();
        pendingAdmin = nextAdmin;
        emit AdminTransferStarted(admin, nextAdmin);
    }

    /// @notice Accepts a pending admin transfer.
    function acceptAdmin() external {
        address next = pendingAdmin;
        if (next == address(0)) revert NoPendingAdmin();
        if (msg.sender != next) revert NotPendingAdmin(msg.sender);
        address previous = admin;
        admin = next;
        pendingAdmin = address(0);
        emit AdminTransferred(previous, next);
    }

    /// @notice Cancels a pending admin transfer.
    function cancelAdminTransfer() external onlyAdmin {
        address next = pendingAdmin;
        if (next == address(0)) revert NoPendingAdmin();
        pendingAdmin = address(0);
        emit AdminTransferCancelled(admin, next);
    }

    /// @dev Shared grant path. Emits only when the bit changes.
    function _grant(uint256 role, address account) private {
        if (account == address(0)) revert ZeroAddress();
        uint256 beforeBits = _roleBits[account];
        uint256 afterBits = beforeBits.add(role);
        if (afterBits == beforeBits) return;
        _roleBits[account] = afterBits;
        emit RoleGranted(role, account, msg.sender);
    }

    /// @dev Shared revoke path. Emits only when the bit changes.
    function _revoke(uint256 role, address account) private {
        if (account == address(0)) revert ZeroAddress();
        uint256 beforeBits = _roleBits[account];
        uint256 afterBits = beforeBits.remove(role);
        if (afterBits == beforeBits) return;
        _roleBits[account] = afterBits;
        emit RoleRevoked(role, account, msg.sender);
    }
}
