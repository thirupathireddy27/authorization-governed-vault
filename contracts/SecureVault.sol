// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IAuthorizationManager {
    function verifyAuthorization(
        address vault,
        address recipient,
        uint256 amount,
        uint256 nonce,
        bytes calldata signature
    ) external returns (bool);
}

contract SecureVault {
    IAuthorizationManager public immutable authManager;

    uint256 public totalWithdrawn;

    event Deposit(address indexed from, uint256 amount);
    event Withdrawal(address indexed to, uint256 amount);

    constructor(address _authManager) {
        require(_authManager != address(0), "INVALID_AUTH_MANAGER");
        authManager = IAuthorizationManager(_authManager);
    }

    receive() external payable {
        emit Deposit(msg.sender, msg.value);
    }

    function withdraw(
        address payable recipient,
        uint256 amount,
        uint256 nonce,
        bytes calldata signature
    ) external {
        require(amount > 0, "INVALID_AMOUNT");
        require(address(this).balance >= amount, "INSUFFICIENT_VAULT_BALANCE");

        // STEP 1: Authorization check (external call)
        bool ok = authManager.verifyAuthorization(
            address(this),
            recipient,
            amount,
            nonce,
            signature
        );
        require(ok, "AUTHORIZATION_FAILED");

        // STEP 2: State update FIRST (invariant safety)
        totalWithdrawn += amount;

        // STEP 3: Transfer funds
        (bool sent, ) = recipient.call{value: amount}("");
        require(sent, "TRANSFER_FAILED");

        emit Withdrawal(recipient, amount);
    }
}
