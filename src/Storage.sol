// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {ERC721URIStorage, ERC721} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {DomainFormatter} from "./utils/DomainFormatter.sol";

contract DomainStorage is ERC721URIStorage {
    uint256 public domainID;
    mapping(bytes32 => uint256) public domain_to_tokenID;
    mapping(address => string[]) public reverse_records;

    /* ========== EVENTS ========== */

    // Events to record domain TXs.
    event DomainRegistered(uint256 indexed tokenID, string domain, address indexed owner);
    event DomainTransferred(uint256 indexed tokenID, address indexed from, address indexed to, string domain);

    /* ========== MODIFIERS ========== */

    /// @notice To ensure that the address is valid
    modifier validAddress(address addr) {
        require(addr != address(0), "Invalid address!");
        _;
    }

    constructor() ERC721("DomainNFT", "domain") {
        domainID = 0;
    }

    /* ========== METHODS ========== */

    /// @notice Register a domain for a specific owner and returns the token ID.
    /// @param owner: The address of the domain owner.
    function registerDomainFor(address owner, string memory name) public validAddress(owner) returns (uint256) {
        string memory normalized = DomainFormatter.normalize(name);
        bytes32 key = keccak256(bytes(normalized));
        require(domain_to_tokenID[key] == 0, "Domain already registered!");

        domainID++;
        domain_to_tokenID[key] = domainID;

        _safeMint(owner, domainID);
        _setTokenURI(domainID, normalized);
        _addReverseRecord(owner, normalized);

        emit DomainRegistered(domainID, normalized, owner);
        return domainID;
    }

    /// @notice Register a domain if not already registered, or retrieve the existing token ID.
    /// @param owner: The address of the domain owner.
    function registerOrRetrieveDomain(address owner, string memory name) public validAddress(owner) returns (uint256) {
        uint256 tokenID = queryIDByName(name);
        if (tokenID == 0) {
            tokenID = this.registerDomainFor(owner, name);
        }
        return tokenID;
    }

    /// @notice Transfer a domain from one owner to another.
    /// 	Note: This method always approves the contract to transfer the token on behalf of the current owner.
    /// @param from: The current owner of the domain.
    /// @param to: The new owner of the domain.
    /// @param tokenID: The token ID of the domain.
    function transferDomain(address from, address to, uint256 tokenID) public validAddress(to) {
        string memory domain_name = tokenURI(tokenID);
        _removeReverseRecord(from, domain_name);
        _addReverseRecord(to, domain_name);

        _approve(address(this), tokenID, address(0));
        _safeTransfer(from, to, tokenID);

        emit DomainTransferred(tokenID, from, to, domain_name);
    }

    /// @notice Resolve a domain name to its owner's address.
    /// @param name: The domain name to resolve.
    function resolve(string memory name) external view returns (address) {
        string memory normalized = DomainFormatter.normalize(name);
        bytes32 key = keccak256(bytes(normalized));
        uint256 tokenID = domain_to_tokenID[key];
        require(tokenID != 0, "Domain not registered!");
        return ownerOf(tokenID);
    }

    /// @notice Reverse resolve an owner's address to their domain names.
    /// @param owner: The address of the domain owner.
    function reverseResolve(address owner) external view returns (string[] memory) {
        return reverse_records[owner];
    }

    /* ========== VIEW FUNCTIONS ========== */

    /// @notice Get the total number of registered domains.
    function totalDomains() external view returns (uint256) {
        return domainID;
    }

    /// @notice Query the token ID associated with a domain name.
    /// @param name: The domain name to query.
    /// @return tokenID: The token ID of the domain, or 0 if not registered.
    function queryIDByName(string memory name) public view returns (uint256) {
        string memory normalized = DomainFormatter.normalize(name);
        bytes32 key = keccak256(bytes(normalized));
        return domain_to_tokenID[key];
    }

    /* ========== HELPER FUNCTIONS ========== */

    /// @notice Add a owner -> domain record.
    function _addReverseRecord(address owner, string memory domain) internal {
        reverse_records[owner].push(domain);
    }

    /// @notice Remove a owner -> domain record for the mapping.
    function _removeReverseRecord(address owner, string memory domain) internal {
        string[] storage records = reverse_records[owner];
        for (uint256 i = 0; i < records.length; i++) {
            if (keccak256(bytes(records[i])) == keccak256(bytes(domain))) {
                records[i] = records[records.length - 1];
                records.pop();
                break;
            }
        }
    }
}
