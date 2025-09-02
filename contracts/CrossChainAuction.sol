// SPDX-License-Identifier: MIT-LICENSED
pragma solidity ^0.8.28;
// 6. 跨链拍卖：
//   - 使用 Chainlink 的 CCIP 功能，实现 NFT 跨链拍卖。
//   - 允许用户在不同链上参与拍卖。

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@chainlink/contracts/src/v0.8/ccip/interfaces/IRouterClient.sol";
import "@chainlink/contracts/src/v0.8/ccip/libraries/Client.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./interfaces/IAuction.sol";

contract CrossChainAuction is
    Initializable,
    UUPSUpgradeable,
    OwnableUpgradeable
{
    using SafeERC20 for IERC20;
    IRouterClient public ccipRouter;
    mapping(uint64 => address) public chainFactory;
    address public ccipFeeToken;
    address public auctionAddr;
    event CrossChainBidInitiated(
        address indexed bidder,
        address indexed auction,
        uint64 destinationChainId,
        address currency,
        uint256 amount
    );
    event CrossChainBidReceived(
        address indexed bidder,
        address indexed auction,
        address currency,
        uint256 amount
    );

    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _ccipRouter,
        address _ccipFeeToken,
        address _auctionAddr
    ) external initializer {
        __Ownable_init();
        __UUPSUpgradeable_init();
        require(_ccipRouter != address(0), "Invalid CCIP router");
        require(_ccipFeeToken != address(0), "Invalid CCIP fee token");

        ccipRouter = IRouterClient(_ccipRouter);
        ccipFeeToken = _ccipFeeToken;        
        auctionAddr = _auctionAddr;
    }

    function setChainFactory(
        uint64 chainId,
        address factory
    ) external onlyOwner {
        require(factory != address(0), "Invalid factory address");
        chainFactory[chainId] = factory;
    }

    function setCcipFeeToken(address token) external onlyOwner {
        require(token != address(0), "Invalid fee token address");
        ccipFeeToken = token;
    }

    function crossChainBid(
        uint64 destinationChainId,
        address auction,
        address currency,
        uint256 amount,
        uint256 maxFee
    ) external payable returns (bytes32 messageId) {
        require(
            chainFactory[destinationChainId] != address(0),
            "Unsupported chain"
        );
        require(auction != address(0), "Invalid auction address");
        require(currency != address(0), "Invalid currency address");
        require(amount > 0, "Amount must be greater than zero");

        bytes memory data = abi.encodeWithSignature(
            "receiveCrossChainBid(address,address,address,uint256)",
            msg.sender,
            auction,
            currency,
            amount
        );

        Client.EVM2AnyMessage memory message = Client.EVM2AnyMessage({
            receiver: abi.encode(auction),
            data: data,
            tokenAmounts: currency == address(0)
                ? new Client.EVMTokenAmount[](0)
                : (new Client.EVMTokenAmount[](1)),
            feeToken: ccipFeeToken,
            extraArgs: Client._argsToBytes(
                Client.EVMExtraArgsV1({gasLimit: 200_000})
            )
        });

        if (currency != address(0)) {
            IERC20 token = IERC20(currency);
            token.transferFrom(msg.sender, address(this), amount);
            token.approve(address(ccipRouter), amount);
            message.tokenAmounts[0] = Client.EVMTokenAmount({
                token: currency,
                amount: amount
            });
        }else {
            require(
                msg.value > 0,
                "Insufficient ETH for CCIP fee"
            );            
        }
        IERC20(ccipFeeToken).approve(address(ccipRouter), maxFee);
        emit CrossChainBidInitiated(
            msg.sender,
            auction,
            destinationChainId,
            currency,
            amount
        );

        return messageId;
    }

    receive() external payable {
        // 接收 ETH
    }

    function receiveCrossChainBid(address bider, address currency, uint256 amount)  external {
        bool isKnownFactory = false;
        uint64[] memory chainIds = getSupportedChainIds();
        for (uint64 i = 0; i < chainIds.length; i++) {
            if (chainFactory[chainIds[i]] == msg.sender) {
                isKnownFactory = true;
                break;
            }
        }
        require(isKnownFactory, "Only from known factories");

        
        
        if (currency != address(0)) {
            IAuction(auctionAddr).placeBid{value:amount}(
                currency,
                amount
            );
        } else {
            IAuction(auctionAddr).placeBid(currency, amount);
        }
        emit CrossChainBidReceived(
            bider,
            address(this),
            currency,
            amount
        );
    }

    function getSupportedChainIds() public pure returns (uint64[] memory) {
        uint64[] memory ids = new uint64[](1);
        ids[0] = 1;
        return ids;
    }

    
    function _authorizeUpgrade(
        address newImplementation
    ) internal override onlyOwner {}
}