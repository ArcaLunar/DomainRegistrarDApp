// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test} from "forge-std/Test.sol";
import {DomainStorage} from "../src/Storage.sol";
import {DomainFormatter} from "../src/utils/DomainFormatter.sol";

/// @notice Test contract for Storage.sol.
///     Several sample domains are registered in the setUp() method.
contract StorageTest is Test {
    DomainStorage storageContract;
    address[] owners;

    function setUp() public {
        storageContract = new DomainStorage();

        // register sample domains
        owners.push(address(1));
        owners.push(address(2));
        owners.push(address(3));

        for (uint256 i = 0; i < owners.length; i++) {
            storageContract.registerDomainFor(owners[i], DomainFormatter.concat("domain", vm.toString(i)));
        }
    }

    function test_InitialDomainIDs() public view {
        assertEq(storageContract.domainID(), 3);
    }

    function test_DuplicateRegistration() public {
        vm.expectRevert("Domain already registered!");
        storageContract.registerDomainFor(owners[0], "domain0");
    }

    function test_Registration() public {
        uint256 tokenID = storageContract.registerDomainFor(address(4), "newdomain");
        assertEq(tokenID, 4);
        assertEq(storageContract.ownerOf(tokenID), address(4));
    }

    function test_TransferDomain() public {
        uint256 tokenID = 2; // domain1 owned by address(2)
        storageContract.transferDomain(address(2), address(4), tokenID);
        assertEq(storageContract.ownerOf(tokenID), address(4));
    }

    function test_InvalidAddress() public {
        vm.expectRevert("Invalid address!");
        storageContract.registerDomainFor(address(0), "invalid");
    }

    function test_TransferToInvalidAddress() public {
        vm.expectRevert("Invalid address!");
        storageContract.transferDomain(address(2), address(0), 2);
    }

    function test_ReverseRecords() public view {
        string[] memory records = storageContract.reverseResolve(owners[1]);
        assertEq(records.length, 1);
        assertEq(records[0], "domain1.ntu");
    }

    function test_DomainToTokenIDMapping() public view {
        bytes32 key = keccak256(bytes("domain2.ntu"));
        uint256 tokenID = storageContract.domain_to_tokenID(key);
        assertEq(tokenID, 3);
    }

    function test_Resolve() public view {
        address owner = storageContract.resolve("domain0");
        assertEq(owner, owners[0]);
    }

    function test_ReverseResolve() public view {
        string[] memory domains = storageContract.reverseResolve(owners[2]);
        assertEq(domains.length, 1);
        assertEq(domains[0], "domain2.ntu");
    }

    function test_ResolveUnregisteredDomain() public {
        vm.expectRevert("Domain not registered!");
        storageContract.resolve("nonexistent");
    }

    function test_TransferDomainUpdatesReverseRecords() public {
        uint256 tokenID = 1; // domain0 owned by address(1)
        storageContract.transferDomain(address(1), address(4), tokenID);

        string[] memory oldOwnerRecords = storageContract.reverseResolve(address(1));
        assertEq(oldOwnerRecords.length, 0);

        string[] memory newOwnerRecords = storageContract.reverseResolve(address(4));
        assertEq(newOwnerRecords.length, 1);
        assertEq(newOwnerRecords[0], "domain0.ntu");
    }

    function test_ReverseResolveAfterTransfer() public {
        storageContract.transferDomain(address(2), address(5), 2);
        storageContract.transferDomain(address(3), address(5), 3);

        string[] memory newOwnerRecords = storageContract.reverseResolve(address(5));
        assertEq(newOwnerRecords.length, 2);
        assertEq(newOwnerRecords[0], "domain1.ntu");
        assertEq(newOwnerRecords[1], "domain2.ntu");
    }
}
