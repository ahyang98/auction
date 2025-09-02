// SPDX-License-Identifier: MIT-LICENSED
pragma solidity ^0.8.28;
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
// 2. 拍卖合约：
//   - 实现一个拍卖合约，支持以下功能：
//   - 创建拍卖：允许用户将 NFT 上架拍卖。
//   - 出价：允许用户以 ERC20 或以太坊出价。
//   - 结束拍卖：拍卖结束后，NFT 转移给出价最高者，资金转移给卖家。
interface IAuction {
    // 出价
    struct Bid {
        address bidder;
        uint256 amount;
        address currency; // ERC20 token address used for bidding
        uint256 timestamp;
        uint256 usdValue; // USD value of the bid        
    }

    // 出价事件
    event BidPlaced(
        address indexed bidder,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 amount,
        address currency,
        uint256 usdValue
    );
    
    //拍卖创建事件
    event AuctionCreated(
        address indexed seller,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 startPriceUsd,
        uint256 startTime,
        uint256 endTime
    );

    //拍卖结束事件
    event AuctionEnded(
        address indexed winner,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 finalPriceUsd,
        uint256 amount,
        address currency,
        uint256 timestamp
    );

    function placeBid(
        address currency,
        uint256 amount        
    ) external payable;

    function endAuction() external;
}