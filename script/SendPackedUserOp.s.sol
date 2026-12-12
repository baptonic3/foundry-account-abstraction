// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {PackedUserOperation} from "lib/account-abstraction/contracts/interfaces/PackedUserOperation.sol";
import {IEntryPoint} from "lib/account-abstraction/contracts/interfaces/IEntryPoint.sol";

import {HelperConfig} from "./HelperConfig.s.sol";

contract SendPackedUserOp is Script {
    using MessageHashUtils for bytes32;

    function run() public {}

    function generateSignedUserOperation(
        bytes memory callData,
        HelperConfig.NetworkConfig memory config
    ) public view returns (PackedUserOperation memory) {
        uint256 nonce = vm.getNonce(config.account);

        // 1. Generate the unsigned data
        PackedUserOperation memory userOp = _generateUnsignedUserOperation(
            callData,
            config.account,
            nonce
        );

        // 2. Get the userOpHash
        bytes32 userOpHash = IEntryPoint(config.entryPoint).getUserOpHash(userOp);
        bytes32 digest = userOpHash.toEthSignedMessageHash(); // correctly formatted hash as per EIP-191

        // 3. Sign the userOp 
        (uint v, bytes32 r, bytes32 s) = vm.sign(config.account, digest); 

        userOp.signature = abi.encodePacked(r, s, v); // Note the order

        return userOp;
    }

    function _generateUnsignedUserOperation(
        bytes memory callData,
        address sender,
        uint256 nonce
    ) internal pure returns (PackedUserOperation memory) {
        uint128 verificationGasLimit = 16_777_216;
        uint128 callGasLimit = verificationGasLimit;
        uint128 maxPriorityFeePerGas = 256;
        uint128 maxFeePerGas = maxPriorityFeePerGas;

        return
            PackedUserOperation({
                sender: sender,
                nonce: nonce,
                initCode: "",
                callData: callData,
                accountGasLimits: bytes32(
                    (uint256(verificationGasLimit) << 128 | callGasLimit)
                ), // Concatenate the two gas limits using bit manipulation
                preVerificationGas: verificationGasLimit,
                gasFees: bytes32((uint256(maxPriorityFeePerGas) << 128) | maxFeePerGas),
                paymasterAndData: "",
                signature: ""
            });
    }
}
