// SPDX-License-Identifier: MIT-LICENSED
pragma solidity ^0.8.28;
// 1. NFT 合约：
//   - 使用 ERC721 标准实现一个 NFT 合约。
//   - 支持 NFT 的铸造和转移。

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract NFT is ERC721, Ownable {
    uint256 public nextTokenId;

    constructor(
        string memory name,
        string memory symbol
    ) ERC721(name, symbol) Ownable(msg.sender) {        
        _mint(msg.sender, 1);
    }
}
