// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract RewardToken {
    string public constant name = "Riuk Reward";
    string public constant symbol = "RWD";
    uint8 public constant decimals = 18;
    uint256 public totalSupply;
    address public minter;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function setMinter(address _minter) external {
        require(minter == address(0), "Minter deja defini");
        minter = _minter;
    }

    function mint(address to, uint256 amount) external {
        require(msg.sender == minter, "Pas minter");
        totalSupply += amount;
        balanceOf[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}

contract StakingVault {
    RewardToken public immutable reward;
    address public owner;
    address public signer;
    uint256 public rewardRate = 1e15;   // RWD par seconde et par ETH staké
    uint256 public totalStaked;

    struct Position {
        uint128 amount;
        uint64 lastUpdate;
        uint64 unlockTime;
    }

    mapping(address => Position) public positions;
    mapping(address => uint256) public pendingRewards;
    mapping(bytes32 => bool) public usedBonus;
    address[] public stakers;

    modifier onlyOwner() {
        require(msg.sender == owner, "Pas owner");
        _;
    }

    constructor(RewardToken _reward) {
        reward = _reward;
        owner = msg.sender;
    }

    function stake(uint256 lockDays) external payable {
        require(msg.value > 0, "Montant nul");
        _update(msg.sender);
        Position storage p = positions[msg.sender];
        if (p.amount == 0) {
            stakers.push(msg.sender);
        }
        p.amount += uint128(msg.value);
        p.unlockTime = uint64(block.timestamp + lockDays * 1 days);
        totalStaked += msg.value;
    }

    function _update(address user) internal {
        Position storage p = positions[user];
        if (p.amount > 0) {
            pendingRewards[user] += (block.timestamp - p.lastUpdate) * p.amount * rewardRate / 1e18;
        }
        p.lastUpdate = uint64(block.timestamp);
    }

    function withdraw() external {
        Position memory p = positions[msg.sender];
        require(p.amount > 0, "Rien a retirer");
        require(block.timestamp >= p.unlockTime, "Verrouille");
        _update(msg.sender);
        (bool ok, ) = msg.sender.call{value: p.amount}("");
        require(ok, "Echec");
        totalStaked -= p.amount;
        positions[msg.sender].amount = 0;
    }

    function claim(address user) external {
        _update(user);
        uint256 r = pendingRewards[user];
        pendingRewards[user] = 0;
        reward.mint(msg.sender, r);
    }

    function claimBonus(uint256 amount, uint8 v, bytes32 r, bytes32 s) external {
        bytes32 h = keccak256(abi.encodePacked(msg.sender, amount));
        require(!usedBonus[h], "Bonus deja utilise");
        require(ecrecover(h, v, r, s) == signer, "Signature invalide");
        usedBonus[h] = true;
        reward.mint(msg.sender, amount);
    }

    function setRewardRate(uint256 newRate) external {
        require(tx.origin == owner, "Pas owner");
        rewardRate = newRate;
    }

    function setSigner(address newSigner) external onlyOwner {
        signer = newSigner;
    }

    function distributeBonusToAll(uint256 bonus) external onlyOwner {
        for (uint256 i = 0; i < stakers.length; i++) {
            pendingRewards[stakers[i]] += bonus;
        }
    }

    function emergencyWithdraw(address payable to) external onlyOwner {
        to.transfer(address(this).balance);
    }

    receive() external payable {}
}