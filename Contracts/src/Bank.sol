// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @dev Minimal ERC20 interface
interface IERC20 {
    function transfer(address to, uint256 amt) external returns (bool);
    function transferFrom(address from, address to, uint256 amt) external returns (bool);
    function balanceOf(address a) external view returns (uint256);
}

contract Bank {
    // --- Immutable config ---
    IERC20 public immutable token;        // Mock USDT

    // --- Roles & control ---
    address public owner;                 // Primary admin
    address public game;                  // Only this contract can pull/pay stakes
    bool    public paused;

    // --- Multisig ---
    address[] public signers;             // Multisig participants
    uint8    public minSignatures;        // e.g., 2 of 3 required
    mapping(bytes32 => mapping(address => bool)) public approvals;
    mapping(bytes32 => uint8) public approvalCount;

    // --- Events ---
    event OwnerChanged(address indexed oldOwner, address indexed newOwner);
    event GameUpdated(address indexed oldGame, address indexed newGame);
    event Paused(bool status);
    event LiquidityAdded(address indexed by, uint256 amount);
    event LiquidityWithdrawn(address indexed to, uint256 amount);
    event StakePulled(address indexed from, uint256 amount);
    event Payout(address indexed to, uint256 amount);
    event FeePaid(address indexed to, uint256 amount);
    event TxApproved(bytes32 indexed txHash, address indexed signer, uint8 approvals);
    event TxExecuted(bytes32 indexed txHash);

    // --- Modifiers ---
    modifier onlyOwner() {
        require(msg.sender == owner, "NOT_OWNER"); _;
    }
    modifier onlyGame() {
        require(msg.sender == game, "NOT_GAME"); _;
    }
    modifier whenNotPaused() {
        require(!paused, "PAUSED"); _;
    }
    modifier onlySigner() {
        bool valid;
        for (uint i; i < signers.length; i++) {
            if (signers[i] == msg.sender) {
                valid = true;
                break;
            }
        }
        require(valid, "NOT_SIGNER");
        _;
    }

    constructor(address token_, address owner_, address[] memory _signers, uint8 _minSignatures) {
        require(token_ != address(0) && owner_ != address(0), "ZERO_ADDR");
        require(_signers.length >= _minSignatures && _minSignatures > 0, "BAD_SIG_SETUP");
        token = IERC20(token_);
        owner = owner_;
        signers = _signers;
        minSignatures = _minSignatures;
    }

    // -------- Owner controls --------

    function setGame(address newGame) external onlyOwner {
        emit GameUpdated(game, newGame);
        game = newGame;
    }

    function setPaused(bool s) external onlyOwner {
        paused = s;
        emit Paused(s);
    }

    /// @notice Owner adds house liquidity (requires prior token.approve)
    function addLiquidity(uint256 amount) external onlyOwner whenNotPaused {
        require(amount > 0, "AMT=0");
        require(token.transferFrom(msg.sender, address(this), amount), "TRANSFER_FROM_FAIL");
        emit LiquidityAdded(msg.sender, amount);
    }

    // -------- Multisig-protected functions --------

    /// @notice Withdraw liquidity - requires multiple signer approvals
    function withdrawLiquidity(uint256 amount, address to) external onlySigner whenNotPaused {
        require(to != address(0), "ZERO_ADDR");
        require(amount > 0, "AMT=0");

        bytes32 txHash = keccak256(abi.encodePacked("WITHDRAW", amount, to, block.chainid));
        _collectApproval(txHash);

        if (approvalCount[txHash] >= minSignatures) {
            delete approvalCount[txHash];
            require(token.transfer(to, amount), "TRANSFER_FAIL");
            emit LiquidityWithdrawn(to, amount);
            emit TxExecuted(txHash);
        }
    }

    /// @notice Change owner - requires multiple signer approvals
    function changeOwner(address newOwner) external onlySigner {
        require(newOwner != address(0), "ZERO_ADDR");
        bytes32 txHash = keccak256(abi.encodePacked("CHANGE_OWNER", newOwner, block.chainid));
        _collectApproval(txHash);

        if (approvalCount[txHash] >= minSignatures) {
            delete approvalCount[txHash];
            emit OwnerChanged(owner, newOwner);
            owner = newOwner;
            emit TxExecuted(txHash);
        }
    }

    function _collectApproval(bytes32 txHash) internal {
        require(!approvals[txHash][msg.sender], "ALREADY_APPROVED");
        approvals[txHash][msg.sender] = true;
        approvalCount[txHash]++;
        emit TxApproved(txHash, msg.sender, approvalCount[txHash]);
    }

    // -------- Game-only money movement --------

    function pullStake(address from, uint256 amount) external onlyGame whenNotPaused {
        require(from != address(0), "ZERO_ADDR");
        require(amount > 0, "AMT=0");
        require(token.transferFrom(from, address(this), amount), "TRANSFER_FROM_FAIL");
        emit StakePulled(from, amount);
    }

    function payOut(address to, uint256 amount) external onlyGame whenNotPaused {
        require(to != address(0), "ZERO_ADDR");
        require(amount > 0, "AMT=0");
        require(token.transfer(to, amount), "TRANSFER_FAIL");
        emit Payout(to, amount);
    }

    function payFee(address to, uint256 amount) external onlyGame whenNotPaused {
        require(to != address(0), "ZERO_ADDR");
        require(amount > 0, "AMT=0");
        require(token.transfer(to, amount), "TRANSFER_FAIL");
        emit FeePaid(to, amount);
    }

    // -------- Views --------
    function bankBalance() external view returns (uint256) {
        return token.balanceOf(address(this));
    }

    function getSigners() external view returns (address[] memory) {
        return signers;
    }
}
