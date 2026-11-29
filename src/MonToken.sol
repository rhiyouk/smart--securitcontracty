// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;


/// @title MonToken — un token simple
contract MonToken {
    
    string public constant name = "MonToken";
    string public constant symbol = "MTK";
    uint8 public constant decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance; 

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    constructor(uint256 _initialSupply) {
        totalSupply = _initialSupply * 10 ** uint256(decimals);
        balanceOf[msg.sender] = totalSupply;
    }

    // les 5 fomctions du standars restant,
    //transfer, mint, burn, approval, transferFrom

    function transfer(address _to, uint256 _value) public returns (bool success) {
        require(_to != address(0), "Adresse invalide");
        require(balanceOf[msg.sender] >= _value, "Solde insuffisant");

        balanceOf[msg.sender] -= _value;
        balanceOf[_to] += _value;

        emit Transfer(msg.sender, _to, _value);
        return true;
    }

    function mint(address _to, uint256 _value) public returns (bool success) {
        require(_value > 0, "Valeur invalide");

        totalSupply += _value;
        balanceOf[_to] += _value;

        emit Transfer(address(0), _to, _value);
        return true;
    }

    function burn(uint256 _value) public returns (bool success) {
        require(_value > 0, "Valeur invalide");
        require(balanceOf[msg.sender] >= _value, "Solde insuffisant");

        balanceOf[msg.sender] -= _value;
        totalSupply -= _value;

        emit Transfer(msg.sender, address(0), _value);
        return true;
    }

    function approve(address _spender, uint256 _value) public returns (bool success) {
        require(_spender != address(0), "Adresse invalide");

        allowance[msg.sender][_spender] = _value;

        emit Approval(msg.sender, _spender, _value);
        return true;
    }

    function transferFrom(address _from, address _to, uint256 _value) public returns (bool success) {
        require(_from != address(0), "Adresse invalide");
        require(_to != address(0), "Adresse invalide");
        require(balanceOf[_from] >= _value, "Solde insuffisant");
        require(allowance[_from][msg.sender] >= _value, "Autorisation insuffisante");

        balanceOf[_from] -= _value;
        balanceOf[_to] += _value;
        allowance[_from][msg.sender] -= _value;

        emit Transfer(_from, _to, _value);
        return true;
    }



}
