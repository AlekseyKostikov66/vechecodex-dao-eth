// contracts/mocks/VecheTokenMock.sol
// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;
contract VecheTokenMock {
    address[] private _members;
    mapping(address => bool) private _is;
    function addMember(address a) external { if (!_is[a]) { _is[a] = true; _members.push(a); } }
    function isMember(address a) external view returns (bool) { return _is[a]; }
    function getAllMembers() external view returns (address[] memory) { return _members; }
    function memberCount() external view returns (uint256) { return _members.length; }
}