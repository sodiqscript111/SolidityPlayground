// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract CreateInvoice {

enum Status { Pending, Paid, Cancelled }

struct Invoice {
    uint256 id;
    address merchant;
    address payer;
    string description;
    uint256 cost;
    uint256 createdAt;
    uint256 expirationTime;
    uint256 paidAt;
    Status status;
}
    mapping(address => Invoice[]) public invoices;

    address public owner;
    uint256 public feePercent = 2; // 2%

    constructor() {
        owner = msg.sender;
    }

    function createInvoice(string memory name, uint256 cost) public {
        invoices[msg.sender].push(
            Invoice({
                name: name,
                cost: cost,
                createdAt: block.timestamp,
                paid: false
            })
        );
    }

    function payInvoice(address merchant, uint256 index) public payable {
        Invoice storage inv = invoices[merchant][index];

        require(!inv.paid, "Already paid");
        require(msg.value == inv.cost, "Incorrect amount");

        // 🔴 CALL PRIVATE FUNCTION
        (uint256 fee, uint256 merchantAmount) = _calculateFee(msg.value);

        inv.paid = true;

        // send merchant their part
        payable(merchant).transfer(merchantAmount);

        // send YOU (platform) your fee
        payable(owner).transfer(fee);
    }

    // 🔒 PRIVATE / INTERNAL FUNCTION
    function _calculateFee(uint256 amount)
        internal
        view
        returns (uint256 fee, uint256 remaining)
    {
        fee = (amount * feePercent) / 100;
        remaining = amount - fee;
    }

    function _
}

