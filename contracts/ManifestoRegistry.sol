// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

import {IDAO} from "@aragon/osx-commons-contracts/src/dao/IDAO.sol";
import {PluginCloneable} from "@aragon/osx-commons-contracts/src/plugin/PluginCloneable.sol";

/**
 * @title ManifestoRegistry
 * @notice Хранит текущий хеш манифеста DAO (например, IPFS CID) и версию.
 *         Обновление — только через governance (UPDATE_PERMISSION).
 */
contract ManifestoRegistry is PluginCloneable {
    bytes32 public constant UPDATE_PERMISSION_ID = keccak256("UPDATE_PERMISSION");

    bytes32 public currentHash;      // например, CID IPFS, упакованный в bytes32
    uint256 public currentVersion;
    string  public currentURI;       // например, "ipfs://bafy..."

    event ManifestoUpdated(bytes32 indexed newHash, string newURI, uint256 version, address indexed by);

    function initialize(IDAO _dao, bytes32 _initialHash, string calldata _initialURI) external initializer {
        __PluginCloneable_init(_dao);
        currentHash = _initialHash;
        currentURI = _initialURI;
        currentVersion = 1;
        emit ManifestoUpdated(_initialHash, _initialURI, 1, msg.sender);
    }

    /// @notice Обновить манифест. Требует UPDATE_PERMISSION.
    function updateManifesto(bytes32 _newHash, string calldata _newURI) external auth(UPDATE_PERMISSION_ID) {
        require(_newHash != bytes32(0), "empty hash");
        currentHash = _newHash;
        currentURI = _newURI;
        currentVersion += 1;
        emit ManifestoUpdated(_newHash, _newURI, currentVersion, msg.sender);
    }

    function get() external view returns (bytes32 hash, string memory uri, uint256 version) {
        return (currentHash, currentURI, currentVersion);
    }
}