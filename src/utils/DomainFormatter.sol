// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

library DomainFormatter {
    /**
     * @notice Get the keccak256 hash of the normalized domain name.
     */
    function getKey(string memory domain) external pure returns (string memory normalized, bytes32 key) {
        normalized = normalize(domain);
        key = keccak256(abi.encodePacked(normalized));
    }

    /**
     * @notice Normalize any string: append .ntu suffix if not present, convert to lowercase.
     */
    function normalize(string memory domain) public pure returns (string memory) {
        bytes memory raw = bytes(domain);
        require(raw.length > 0, "Empty domain name.");

        bytes memory lowered = new bytes(raw.length);
        for (uint256 i = 0; i < raw.length; i++) {
            bytes1 char = raw[i];
            if (char >= 0x41 && char <= 0x5A) lowered[i] = bytes1(uint8(char) + 32);
            else lowered[i] = char;
        }

        string memory lowered_str = string(lowered);
        if (hasSuffix(lowered, ".ntu")) {
            // early exit of has .ntu suffix
            require(lowered.length > 4, "Label is Missing!");
            return lowered_str;
        }

        bytes memory extended = new bytes(lowered.length + 4);
        for (uint256 i = 0; i < lowered.length; i++) {
            extended[i] = lowered[i];
        }
        extended[lowered.length] = 0x2e; // '.'
        extended[lowered.length + 1] = 0x6e; // 'n'
        extended[lowered.length + 2] = 0x74; // 't'
        extended[lowered.length + 3] = 0x75; // 'u'

        require(extended.length > 4, "Label is Missing!");
        return string(extended);
    }

    /**
     * @notice Check if the string (in bytes array), has suffix equiv to `suffix`
     */
    function hasSuffix(bytes memory str, string memory suffix) public pure returns (bool) {
        bytes memory suffix_b = bytes(suffix);
        if (str.length < suffix_b.length) return false;
        for (uint256 i = 0; i < suffix_b.length; i++) {
            if (str[str.length + i - suffix_b.length] != suffix_b[i]) return false;
        }
        return true;
    }

    /**
     * @notice Concatenate two strings
     */
    function concat(string memory a, string memory b) external pure returns (string memory) {
        return string(abi.encodePacked(a, b));
    }
}
