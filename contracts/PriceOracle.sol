// SPDX-License-Identifier: MIT-LICENSED
pragma solidity ^0.8.28;

import "./interfaces/IPriceOracle.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
// 4. 集成 Chainlink 预言机
// 5. 价格计算：
//   - 使用 Chainlink 的 feedData 预言机，获取 ERC20 和以太坊到美元的价格。
//   - 在拍卖合约中，将出价金额转换为美元，方便用户比较。
contract PriceOracle is
    IPriceOracle,
    Initializable,
    UUPSUpgradeable,
    OwnableUpgradeable
{
    AggregatorV3Interface public ethUsdPriceFeed;
    mapping(address => AggregatorV3Interface) public tokenPriceFeeds;

    constructor() {
        _disableInitializers();
    }

    function initialize() external initializer {
        __Ownable_init();
    }

    function setEthUsdPriceFeed(address _ethUsdPriceFeed) external onlyOwner {
        require(_ethUsdPriceFeed != address(0), "Invalid price feed address");
        ethUsdPriceFeed = AggregatorV3Interface(_ethUsdPriceFeed);
    }

    function setTokenPriceFeed(
        address token,
        address priceFeed
    ) external onlyOwner {
        require(token != address(0), "Invalid token address");
        require(priceFeed != address(0), "Invalid price feed address");
        tokenPriceFeeds[token] = AggregatorV3Interface(priceFeed);
    }

    function getEthUsdPrice() external view override returns (uint256) {
        (, int256 price, , , ) = ethUsdPriceFeed.latestRoundData();
        require(price > 0, "Invalid ETH/USD price");
        return uint256(price) * 10 ** 10;
    }

    function getTokenUsdPrice(
        address token
    ) external view override returns (uint256) {
        AggregatorV3Interface priceFeed = tokenPriceFeeds[token];
        require(
            address(priceFeed) != address(0),
            "Price feed not set for token"
        );
        (, int256 price, , , ) = priceFeed.latestRoundData();
        require(price > 0, "Invalid token price");
        return uint256(price) * 10 ** (18 - priceFeed.decimals());
    }

    function _authorizeUpgrade(
        address newImplementation
    ) internal override onlyOwner {}
}
