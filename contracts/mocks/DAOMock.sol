// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

import {Action} from "@aragon/osx-commons-contracts/src/executors/IExecutor.sol";

/**
 * @title DAOMock
 * @notice Минимальная заглушка DAO для unit-тестов плагина.
 */
contract DAOMock {
    bytes32 public constant EXECUTE_PERMISSION_ID = keccak256("EXECUTE_PERMISSION");

    function execute(
        bytes32,
        Action[] calldata,
        uint256
    ) external returns (bytes[] memory, uint256) {
        return (new bytes[](0), 0);
    }
}