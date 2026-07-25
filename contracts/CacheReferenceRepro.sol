// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// Emits two updates in one block, so both rows have the same timestamp key.
contract CacheReferenceRepro {
    event ValueSet(uint256 value);

    constructor() {
        emit ValueSet(50);
        emit ValueSet(100);
    }
}
