// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

// 模拟 Chainlink 价格预言机
contract MockPriceFeed is AggregatorV3Interface {
    uint8 public override decimals;
    int256 public latestAnswer; // 最新价格
    uint256 public latestTimestamp; // 最新时间戳

    constructor(uint8 _decimals, int256 _initialPrice) {
        decimals = _decimals;
        latestAnswer = _initialPrice;
        latestTimestamp = block.timestamp;
    }

    // 手动更新价格（测试中调用）
    function setPrice(int256 _newPrice) external {
        latestAnswer = _newPrice;
        latestTimestamp = block.timestamp;
    }

    // 实现接口的其他方法（返回默认值）
    function description() external pure override returns (string memory) {
        return "Mock Price Feed";
    }

    function version() external pure override returns (uint256) {
        return 4;
    }

    function getRoundData(uint80)
        external
        view
        override
        returns (
            uint80 roundId,
            int256 answer,
            uint256 startedAt,
            uint256 updatedAt,
            uint80 answeredInRound
        )
    {
        return (0, latestAnswer, 0, latestTimestamp, 0);
    }

    function latestRoundData()
        external
        view
        override
        returns (
            uint80 roundId,
            int256 answer,
            uint256 startedAt,
            uint256 updatedAt,
            uint80 answeredInRound
        )
    {
        return (0, latestAnswer, 0, latestTimestamp, 0);
    }
}