// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;


/// @title MonToken — un token simple
contract MonToken {
    
    string public constant name = "MonToken";
    string public constant symbol = "MTK";
    uint8 public constant decimals = 18;
    uint256 public totalSupply;
    address private immutable i_owner;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance; 

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    error NotOwner();
    error AdresseInvalide();
    error ValeurNonValide();
    error SoldeInsuffisant();
    error CantMintToThisAddress();
    error AutorisationInsuffisante();
    error CantTransferToThisAddress();
    error CantTransferFromThisAddress();

    constructor(uint256 _initialSupply) {
        i_owner = msg.sender;
        totalSupply = _initialSupply * 10 ** uint256(decimals);
        balanceOf[msg.sender] = totalSupply;
    }

    // les 5 fomctions du standars restant,
    //transfer, mint, burn, approval, transferFrom

    function mint(address _to, uint256 _value) public onlyOwner returns (bool success) {

        if (_value == 0 ) revert ValeurNonValide();

        if (_to == address(0)) revert CantMintToThisAddress();

        totalSupply += _value;
        balanceOf[_to] += _value;

        emit Transfer(address(0), _to, _value);
        return true;
    }

    function burn(uint256 _value) public returns (bool success) {
        if (_value == 0 ) revert ValeurNonValide();
        if (balanceOf[msg.sender] < _value) revert SoldeInsuffisant();

        balanceOf[msg.sender] -= _value;
        totalSupply -= _value;

        emit Transfer(msg.sender, address(0), _value);
        return true;
    }

    function _transfer(address from, address to, uint256 m) internal returns (bool success){

        if(from == address(0)) revert CantTransferFromThisAddress();
        if(to == address(0)) revert CantTransferToThisAddress();
        if(balanceOf[from] < m) revert SoldeInsuffisant();
        if(from != msg.sender && allowance[from][msg.sender] < m ) revert AutorisationInsuffisante();

        balanceOf[from] -= m;
        balanceOf[to] += m;
        if(from != msg.sender) allowance[from][msg.sender] -= m;

        emit Transfer(from, to, m);
        return true;

    }

    function transfer(address _to, uint256 _value) public returns (bool success) {

        return _transfer(msg.sender, _to, _value);

    }

    function transferFrom(address _from, address _to, uint256 _value) public returns (bool success) {

         return _transfer(_from, _to, _value);

    }

    function approve(address _spender, uint256 _value) public returns (bool success) {
        if(_spender == address(0)) revert AdresseInvalide();

        allowance[msg.sender][_spender] = _value;

        emit Approval(msg.sender, _spender, _value);
        return true;
    }

    modifier onlyOwner() {
        if (msg.sender != i_owner) {
            revert NotOwner();
        }
        _;
    }


}
