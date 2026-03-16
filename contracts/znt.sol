// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


contract ZNT {
    // ---------------- ERC20 BASICS ----------------
    string public constant name = "ZNT";
    string public constant symbol = "ZNT";
    uint8 public constant decimals = 18;

    uint256 public totalSupply;

    mapping(address => uint256) private _balanceOf;
    mapping(address => mapping(address => uint256)) private _allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    // ---------------- OWNABLE ----------------
    address public owner;
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    // ---------------- EIP-2612 PERMIT ----------------
    // Allows approvals via signature (useful for exchanges/wallet UX)
    bytes32 public immutable DOMAIN_SEPARATOR;
    // keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");
    bytes32 public constant PERMIT_TYPEHASH =
        0x6e71edae12b1b97f4d1f60370fef10105fa2faae0126114a169c64845d6126c9;

    mapping(address => uint256) public nonces;

    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);

        // Mint fixed 10,000,000 ZNT to deployer
        uint256 supply = 10_000_000 * 10 ** uint256(decimals);
        totalSupply = supply;
        _balanceOf[msg.sender] = supply;
        emit Transfer(address(0), msg.sender, supply);

        uint256 chainId;
        assembly {
            chainId := chainid()
        }

        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256(
                    "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
                ),
                keccak256(bytes(name)),
                keccak256(bytes("1")),
                chainId,
                address(this)
            )
        );
    }

    // ---------------- VIEW FUNCTIONS ----------------
    function balanceOf(address account) external view returns (uint256) {
        return _balanceOf[account];
    }

    function allowance(address holder, address spender) external view returns (uint256) {
        return _allowance[holder][spender];
    }

    // ---------------- TRANSFER / APPROVE ----------------
    function transfer(address to, uint256 value) external returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value) external returns (bool) {
        _approve(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 allowed = _allowance[from][msg.sender];
        require(allowed >= value, "Allowance too low");

        // Decrease allowance (standard behavior)
        unchecked {
            _allowance[from][msg.sender] = allowed - value;
        }
        emit Approval(from, msg.sender, _allowance[from][msg.sender]);

        _transfer(from, to, value);
        return true;
    }

    // Optional helper (some dApps like it)
    function increaseAllowance(address spender, uint256 addedValue) external returns (bool) {
        _approve(msg.sender, spender, _allowance[msg.sender][spender] + addedValue);
        return true;
    }

    function decreaseAllowance(address spender, uint256 subtractedValue) external returns (bool) {
        uint256 current = _allowance[msg.sender][spender];
        require(current >= subtractedValue, "Decreased below zero");
        _approve(msg.sender, spender, current - subtractedValue);
        return true;
    }

    // ---------------- BURN ----------------
    function burn(uint256 value) external returns (bool) {
        _burn(msg.sender, value);
        return true;
    }

    function burnFrom(address from, uint256 value) external returns (bool) {
        uint256 allowed = _allowance[from][msg.sender];
        require(allowed >= value, "Allowance too low");
        unchecked {
            _allowance[from][msg.sender] = allowed - value;
        }
        emit Approval(from, msg.sender, _allowance[from][msg.sender]);
        _burn(from, value);
        return true;
    }

    // ---------------- PERMIT (EIP-2612) ----------------
    function permit(
        address holder,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        require(block.timestamp <= deadline, "Permit expired");

        bytes32 digest = keccak256(
            abi.encodePacked(
                "\x19\x01",
                DOMAIN_SEPARATOR,
                keccak256(
                    abi.encode(
                        PERMIT_TYPEHASH,
                        holder,
                        spender,
                        value,
                        nonces[holder]++,
                        deadline
                    )
                )
            )
        );

        address recovered = ecrecover(digest, v, r, s);
        require(recovered != address(0) && recovered == holder, "Invalid signature");

        _approve(holder, spender, value);
    }

    // ---------------- OWNER UTILITIES ----------------
    // If you want fully decentralized, call this after deployment
    function renounceOwnership() external onlyOwner {
        emit OwnershipTransferred(owner, address(0));
        owner = address(0);
    }

    // ---------------- INTERNALS ----------------
    function _transfer(address from, address to, uint256 value) internal {
        require(to != address(0), "Transfer to zero");
        uint256 bal = _balanceOf[from];
        require(bal >= value, "Balance too low");
        unchecked {
            _balanceOf[from] = bal - value;
            _balanceOf[to] += value;
        }
        emit Transfer(from, to, value);
    }

    function _approve(address holder, address spender, uint256 value) internal {
        require(spender != address(0), "Approve to zero");
        require(holder != address(0), "Approve from zero");
        _allowance[holder][spender] = value;
        emit Approval(holder, spender, value);
    }

    function _burn(address from, uint256 value) internal {
        uint256 bal = _balanceOf[from];
        require(bal >= value, "Balance too low");
        unchecked {
            _balanceOf[from] = bal - value;
            totalSupply -= value;
        }
        emit Transfer(from, address(0), value);
    }
}
