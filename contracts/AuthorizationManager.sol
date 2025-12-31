// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract AuthorizationManager {
    mapping(bytes32 => bool) public usedAuthorizations;

    address public immutable signer;
    uint256 public immutable chainId;

    event AuthorizationConsumed(
        bytes32 indexed authHash,
        address indexed vault,
        address indexed recipient,
        uint256 amount
    );

    constructor(address _signer) {
        signer = _signer;
        chainId = block.chainid;
    }

    function verifyAuthorization(
        address vault,
        address recipient,
        uint256 amount,
        uint256 nonce,
        bytes calldata signature
    ) external returns (bool) {
        bytes32 authHash = keccak256(
            abi.encode(vault, recipient, amount, nonce, chainId)
        );

        require(!usedAuthorizations[authHash], "AUTH_ALREADY_USED");

        bytes32 ethSignedHash = keccak256(
            abi.encodePacked(
                "\x19Ethereum Signed Message:\n32",
                authHash
            )
        );

        address recovered = _recoverSigner(ethSignedHash, signature);
        require(recovered == signer, "INVALID_SIGNATURE");

        usedAuthorizations[authHash] = true;

        emit AuthorizationConsumed(authHash, vault, recipient, amount);
        return true;
    }

    function _recoverSigner(
        bytes32 hash,
        bytes memory signature
    ) internal pure returns (address) {
        require(signature.length == 65, "INVALID_SIGNATURE_LENGTH");

        bytes32 r;
        bytes32 s;
        uint8 v;

        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }

        if (v < 27) v += 27;
        require(v == 27 || v == 28, "INVALID_V");

        return ecrecover(hash, v, r, s);
    }
}
