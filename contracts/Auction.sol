// SPDX-License-Identifier: MIT-LICENSED
pragma solidity ^0.8.28;

import "./interfaces/IAuction.sol";
import "./interfaces/IPriceOracle.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract Auction is
    IAuction,
    Initializable,
    UUPSUpgradeable,
    OwnableUpgradeable
{
    using SafeERC20 for IERC20;
    address public seller;
    address public nftContract;
    uint256 public tokenId;
    uint256 public startPriceUsd;
    uint256 public startTime;
    uint256 public endTime;
    bool public ended;
    Bid public highestBid;

    mapping(address => mapping(address => uint256)) bids;

    // 价格预言机
    IPriceOracle public priceOracle;

    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _seller,
        address _nftContract,
        uint256 _tokenid,
        uint256 _startTime,
        uint256 _endTime,
        uint256 _startPriceUsd,
        IPriceOracle _priceOracle
    ) external initializer {
        __Ownable_init();
        __UUPSUpgradeable_init();

        require(_seller != address(0), "Auction: owner is the zero address");
        seller = _seller;

        require(
            _nftContract != address(0),
            "Auction: NFT contract is the zero address"
        );
        nftContract = _nftContract;
        tokenId = _tokenid;

        require(_startTime <= _endTime, "Invalid time range");
        startTime = _startTime;
        endTime = _endTime;

        require(
            _startPriceUsd > 0,
            "Auction: start price must be greater than zero"
        );
        startPriceUsd = _startPriceUsd;

        require(address(_priceOracle) != address(0), "Invalid price oracle");
        priceOracle = _priceOracle;

        ended = false;

        // 初始化最高出价为起拍价
        highestBid = Bid({
            bidder: address(0),
            currency: address(0),
            amount: 0,
            usdValue: _startPriceUsd,
            timestamp: 0
        });

        emit AuctionCreated(
            seller,
            nftContract,
            tokenId,
            startPriceUsd,
            startTime,
            endTime
        );
    }

    function placeBid(
        address currency,
        uint256 amount
    ) external payable override {
        require(!ended, "Auction: already ended");
        require(block.timestamp >= startTime, "Auction: not started yet");
        require(block.timestamp <= endTime, "Auction: already ended");
        require(amount > 0, "Auction: bid amount must be greater than zero");

        uint256 usdValue = 0;

        if (msg.value > 0) {
            require(
                currency == address(0),
                "Auction: cannot send ETH with ERC20 bid"
            );
            require(
                amount == 0,
                "Auction: cannot send ETH with non-zero amount"
            );
            usdValue = (msg.value * priceOracle.getEthUsdPrice()) / 1e18; // Convert ETH to USD
            amount = msg.value; // ETH amount is the same as the value in wei
        }

        if (currency != address(0)) {
            require(
                amount > 0,
                "Auction: amount must be greater than zero for ERC20 bid"
            );
            require(
                IERC20(currency).balanceOf(msg.sender) >= amount ||
                    IERC20(currency).allowance(msg.sender, address(this)) >=
                    amount,
                "Auction: insufficient balance or allowance"
            );
            require(
                IERC20(currency).transferFrom(
                    msg.sender,
                    address(this),
                    amount
                ),
                "Auction: transfer failed"
            );
            usdValue +=
                (amount * priceOracle.getTokenUsdPrice(currency)) /
                1e18; // Convert ERC20 to USD
        }

        // Check if the bid is higher than the current highest bid
        require(
            usdValue > highestBid.usdValue,
            "Auction: bid must be higher than current highest bid"
        );

        // Update the highest bid
        highestBid = Bid({
            bidder: msg.sender,
            amount: amount,
            currency: currency,
            timestamp: block.timestamp,
            usdValue: usdValue
        });

        bids[msg.sender][currency] += amount;

        emit BidPlaced(
            msg.sender,
            nftContract,
            tokenId,
            amount,
            currency,
            usdValue
        );
    }

    function endAuction() external override {
        require(!ended, "Auction: already ended");
        require(block.timestamp >= endTime, "Auction: auction not ended yet");
        require(
            msg.sender == seller || msg.sender == owner(),
            "Auction: only seller or owner can end auction"
        );

        ended = true;

        if (highestBid.bidder == address(0)) {
            // No bids were placed, return NFT to seller
            IERC721(nftContract).transferFrom(address(this), seller, tokenId);
            return;
        }
        // Transfer NFT to the highest bidder
        IERC721(nftContract).transferFrom(seller, highestBid.bidder, tokenId);

        // Transfer funds to the seller
        if (highestBid.currency == address(0)) {
            (bool success, ) = payable(seller).call{value: highestBid.amount}("");
            require(success, "Auction: ETH transfer to seller failed");
        } else {
            IERC20(highestBid.currency).transfer(seller, highestBid.amount);
        }

        emit AuctionEnded(
            highestBid.bidder,
            nftContract,
            tokenId,
            highestBid.usdValue,
            highestBid.amount,
            highestBid.currency,
            block.timestamp
        );
    }

    receive() external payable {
        // 接收 ETH
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}
