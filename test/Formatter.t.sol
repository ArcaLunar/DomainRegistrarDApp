// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test} from "forge-std/Test.sol";
import {DomainFormatter} from "../src/utils/DomainFormatter.sol";

contract FormatterTest is Test {
    function setUp() public {}

    function test_NormalizeAddsSuffixAndLowercases() public pure {
        string memory input = "ExampleDomain";
        string memory expected = "exampledomain.ntu";
        string memory normalized = DomainFormatter.normalize(input);
        assertEq(normalized, expected);
    }

    function test_NormalizeKeepsExistingSuffix() public pure {
        string memory input = "AnotherDomain.ntu";
        string memory expected = "anotherdomain.ntu";
        string memory normalized = DomainFormatter.normalize(input);
        assertEq(normalized, expected);
    }

    function test_NormalizeEmptyStringReverts() public {
        vm.expectRevert("Empty domain name.");
        DomainFormatter.normalize("");
    }

    function test_NormalizeMissingLabelReverts() public {
        vm.expectRevert("Label is Missing!");
        DomainFormatter.normalize(".ntu");
    }

    function test_HasSuffixTrue() public pure {
        bytes memory str = bytes("mydomain.ntu");
        bool result = DomainFormatter.hasSuffix(str, ".ntu");
        assertTrue(result);
    }

    function test_HasSuffixFalse() public pure {
        bytes memory str = bytes("mydomain.com");
        bool result = DomainFormatter.hasSuffix(str, ".ntu");
        assertFalse(result);
    }

    function test_ContainsNumberSuffix() public pure {
        bytes memory str = bytes("domain123.ntu");
        bool result = DomainFormatter.hasSuffix(str, ".ntu");
        assertTrue(result);
    }

    function test_NormalizeContainsNumber() public pure {
        string memory input = "Domain123";
        string memory expected = "domain123.ntu";
        string memory normalized = DomainFormatter.normalize(input);
        assertEq(normalized, expected);
    }

    function test_Concat() public pure {
        string memory a = "hello";
        string memory b = "world";
        string memory expected = "helloworld";
        string memory result = DomainFormatter.concat(a, b);
        assertEq(result, expected);
    }
}
