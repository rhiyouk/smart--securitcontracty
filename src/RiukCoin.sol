// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RiukCoin — token avec frais, plafond, liste noire et pause
contract RiukCoin {
    string public name = "RiukCoin";
    string public symbol = "RKC";
    uint8 public decimals = 18;
    uint256 public totalSupply;
    uint256 public constant MAX_SUPPLY = 1_000_000e18;

    address public owner;
    address public treasury;
    uint256 public feeBps = 100; // 1 %
    bool public paused;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    mapping(address => bool) public blacklisted;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor(address _treasury) {
        owner = msg.sender;
        treasury = _treasury;
        _mint(msg.sender, 100_000e18);
    }

    function _mint(address to, uint256 amount) internal {
        require(totalSupply + amount <= MAX_SUPPLY, "Max supply");
        totalSupply += amount;
        balanceOf[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(!paused, "Paused");
        require(!blacklisted[from], "Blacklisted");
        uint256 fee = amount * feeBps / 10000;
        uint256 fromBal = balanceOf[from];
        uint256 toBal = balanceOf[to];
        require(fromBal >= amount, "Balance");
        balanceOf[from] = fromBal - amount;
        balanceOf[to] = toBal + amount - fee;
        balanceOf[treasury] += fee;
        emit Transfer(from, to, amount);
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(allowance[from][msg.sender] >= amount, "Allowance");
        _transfer(from, to, amount);
        return true;
    }

    function burnFrom(address from, uint256 amount) external {
        require(allowance[from][msg.sender] >= amount, "Allowance");
        balanceOf[from] -= amount;
        emit Transfer(from, address(0), amount);
    }

    function setFee(uint256 _feeBps) external onlyOwner {
        feeBps = _feeBps;
    }

    function setBlacklist(address user, bool status) external {
        blacklisted[user] = status;
    }

    function pause() external onlyOwner { paused = true; }
    function unpause() public { paused = false; }

    function transferOwnership(address newOwner) external onlyOwner {
        owner = newOwner;
    }
}