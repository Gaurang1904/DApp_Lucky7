// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Bank.sol";

contract Game {
    // ----- Core config -----
    Bank public immutable bank;
    IERC20 public immutable token;

    address public owner;
    bool    public paused;

    uint16  public feeBps = 500;        // 5% fee on profit
    address public feeRecipient;        // treasury wallet

    uint256 public minStake = 1e6;
    uint256 public maxStake = 100e6;
    
    // ----- Multisig config -----
    address[] public signers;
    uint8     public minSignatures;
    mapping(bytes32 => mapping(address => bool)) public approvals;
    mapping(bytes32 => uint8) public approvalCount;

    // ----- Reentrancy -----
    bool private _entered;

    // ----- Events -----
    event OwnerChanged(address indexed oldOwner, address indexed newOwner);
    event Paused(bool status);
    event ParamsUpdated(uint16 feeBps, address feeRecipient, uint256 minStake, uint256 maxStake);
    event BetPlaced(
        address indexed player,
        BetKind kind,
        uint8 number,
        uint256 stake,
        uint8 d1,
        uint8 d2,
        uint8 sum,
        bool win,
        uint256 payoutNet,
        uint256 fee
    );
    event TxApproved(bytes32 indexed txHash, address indexed signer, uint8 approvals);
    event TxExecuted(bytes32 indexed txHash);

    // ----- Enums -----
    enum BetKind { ODD, EVEN, SEVEN, DEDICATED }

    // ----- Modifiers -----
    modifier onlyOwner() {
        require(msg.sender == owner, "NOT_OWNER"); _;
    }
    modifier whenNotPaused() {
        require(!paused, "PAUSED"); _;
    }
    modifier nonReentrant() {
        require(!_entered, "REENTRANT"); _entered = true; _; _entered = false;
    }
    modifier onlySigner() {
        bool valid;
        for (uint i; i < signers.length; i++) {
            if (signers[i] == msg.sender) { valid = true; break; }
        }
        require(valid, "NOT_SIGNER");
        _;
    }

    constructor(
        address bank_,
        address owner_,
        address feeWallet_,
        address[] memory _signers,
        uint8 _minSignatures
    ) {
        require(bank_ != address(0) && owner_ != address(0) && feeWallet_ != address(0), "ZERO_ADDR");
        require(_signers.length >= _minSignatures && _minSignatures > 0, "BAD_SIG_SETUP");

        bank = Bank(bank_);
        token = Bank(bank_).token();

        owner = owner_;
        feeRecipient = feeWallet_;

        signers = _signers;
        minSignatures = _minSignatures;
    }

    // ----- Admin -----

    function setOwner(address newOwner) external onlyOwner {
        require(newOwner != address(0), "ZERO_ADDR");
        emit OwnerChanged(owner, newOwner);
        owner = newOwner;
    }

    function setPaused(bool s) external onlyOwner {
        paused = s;
        emit Paused(s);
    }

    /// @notice Multisig-protected update of feeRecipient and related parameters
    function setParams(uint16 feeBps_, address feeRecipient_, uint256 minStake_, uint256 maxStake_)
        external
        onlySigner
    {
        require(feeRecipient_ != address(0), "ZERO_ADDR");
        require(feeBps_ <= 1000, "FEE_TOO_HIGH");
        require(minStake_ > 0 && maxStake_ >= minStake_, "STAKE_RANGE");

        bytes32 txHash = keccak256(
            abi.encodePacked("SET_PARAMS", feeBps_, feeRecipient_, minStake_, maxStake_, block.chainid)
        );
        _collectApproval(txHash);

        if (approvalCount[txHash] >= minSignatures) {
            delete approvalCount[txHash];
            feeBps = feeBps_;
            feeRecipient = feeRecipient_;
            minStake = minStake_;
            maxStake = maxStake_;
            emit ParamsUpdated(feeBps, feeRecipient, minStake, maxStake);
            emit TxExecuted(txHash);
        }
    }

    function _collectApproval(bytes32 txHash) internal {
        require(!approvals[txHash][msg.sender], "ALREADY_APPROVED");
        approvals[txHash][msg.sender] = true;
        approvalCount[txHash]++;
        emit TxApproved(txHash, msg.sender, approvalCount[txHash]);
    }

    // ----- Betting -----
    function placeBet(BetKind kind, uint8 number, uint256 stake)
        external
        whenNotPaused
        nonReentrant
    {
        require(stake >= minStake && stake <= maxStake, "STAKE_BOUNDS");

        if (kind == BetKind.DEDICATED) {
            require(number >= 2 && number <= 12 && number != 7, "BAD_NUMBER");
        } else {
            number = 0;
        }

        uint256 multiple = _payoutMultiple(kind);

        uint256 preBal = bank.bankBalance();
        require(preBal >= stake * (multiple - 1), "INSUFFICIENT_BANK");

        bank.pullStake(msg.sender, stake);

        uint256 rnd = uint256(
            keccak256(abi.encodePacked(
                msg.sender,
                block.prevrandao,
                blockhash(block.number - 1),
                address(this),
                stake,
                preBal
            ))
        );
        (uint8 d1, uint8 d2, uint8 sum) = _twoDice(rnd);

        bool win = _isWin(kind, number, sum);
        uint256 payoutNet;
        uint256 fee;

        if (win) {
            uint256 grossProfit = stake * (multiple - 1);
            fee = (grossProfit * feeBps) / 10_000;
            uint256 totalPayout = stake * multiple;
            payoutNet = totalPayout - fee;

            bank.payOut(msg.sender, payoutNet);
            if (fee > 0) bank.payFee(feeRecipient, fee);
        }

        emit BetPlaced(msg.sender, kind, number, stake, d1, d2, sum, win, payoutNet, fee);
    }

    // ----- Internals -----
    function _payoutMultiple(BetKind kind) internal pure returns (uint256) {
        if (kind == BetKind.SEVEN) return 7;
        if (kind == BetKind.DEDICATED) return 4;
        return 2;
    }

    function _isWin(BetKind kind, uint8 number, uint8 sum) internal pure returns (bool) {
        if (kind == BetKind.SEVEN) return sum == 7;
        if (kind == BetKind.DEDICATED) return sum == number;
        if (kind == BetKind.ODD)  return sum % 2 == 1;
        if (kind == BetKind.EVEN) return sum % 2 == 0;
        return false;
    }

    function _twoDice(uint256 rnd) internal pure returns (uint8 d1, uint8 d2, uint8 sum) {
        d1 = uint8((rnd % 6) + 1);
        d2 = uint8(((rnd / 6) % 6) + 1);
        sum = d1 + d2;
    }

    // ----- View -----
    function getSigners() external view returns (address[] memory) {
        return signers;
    }
}
