// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract CreateInvoiceERC20 {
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

    event InvoiceCreated(uint256 id, address merchant, uint256 cost);
    event InvoicePaid(uint256 id, address payer, uint256 amount);
    event InvoiceCancelled(uint256 id);
    event FeePercentUpdated(uint256 newFeePercent);

    mapping(uint256 => Invoice) public invoices;
    mapping(address => uint256[]) public merchantInvoices;

    uint256 private nextInvoiceId = 1;

    address public owner;
    uint256 public feePercent = 2; // 2%
    IERC20 public paymentToken;

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can perform this action");
        _;
    }

    constructor(address tokenAddress) {
        owner = msg.sender;
        paymentToken = IERC20(tokenAddress);
    }

    function setFeePercent(uint256 newFeePercent) public onlyOwner {
        require(newFeePercent <= 20, "Fee too high");
        feePercent = newFeePercent;

        emit FeePercentUpdated(newFeePercent);
    }

    function createInvoice(
        string memory description,
        uint256 cost,
        uint256 duration
    ) public {
        require(cost > 0, "Cost must be greater than zero");
        require(bytes(description).length > 0, "Add a description");
        require(duration > 0, "Duration must be greater than zero");

        uint256 invoiceId = nextInvoiceId;
        nextInvoiceId++;

        invoices[invoiceId] = Invoice({
            id: invoiceId,
            merchant: msg.sender,
            payer: address(0),
            description: description,
            cost: cost,
            createdAt: block.timestamp,
            expirationTime: block.timestamp + duration,
            paidAt: 0,
            status: Status.Pending
        });

        merchantInvoices[msg.sender].push(invoiceId);

        emit InvoiceCreated(invoiceId, msg.sender, cost);
    }

    function payInvoice(uint256 invoiceId) public {
        Invoice storage invoice = invoices[invoiceId];

        require(invoice.id != 0, "Invoice does not exist");
        require(msg.sender != invoice.merchant, "Merchant cannot pay own invoice");
        require(invoice.status == Status.Pending, "Invoice is not pending");
        require(block.timestamp < invoice.expirationTime, "Invoice has expired");

        uint256 fee = (invoice.cost * feePercent) / 100;
        uint256 merchantAmount = invoice.cost - fee;

        bool pulled = paymentToken.transferFrom(msg.sender, address(this), invoice.cost);
        require(pulled, "Token payment failed");

        bool ownerPaid = paymentToken.transfer(owner, fee);
        require(ownerPaid, "Fee transfer failed");

        bool merchantPaid = paymentToken.transfer(invoice.merchant, merchantAmount);
        require(merchantPaid, "Merchant transfer failed");

        invoice.payer = msg.sender;
        invoice.paidAt = block.timestamp;
        invoice.status = Status.Paid;

        emit InvoicePaid(invoiceId, msg.sender, invoice.cost);
    }

    function cancelInvoice(uint256 invoiceId) public {
        Invoice storage invoice = invoices[invoiceId];

        require(invoice.id != 0, "Invoice does not exist");
        require(invoice.merchant == msg.sender, "Only merchant can cancel");
        require(invoice.status == Status.Pending, "Invoice is not pending");
        require(block.timestamp < invoice.expirationTime, "Invoice has expired");

        invoice.status = Status.Cancelled;

        emit InvoiceCancelled(invoiceId);
    }

    function checkInvoiceStatus(uint256 invoiceId) public view returns (Status) {
        Invoice storage invoice = invoices[invoiceId];
        require(invoice.id != 0, "Invoice does not exist");

        return invoice.status;
    }

    function getMerchantInvoices(address merchant) public view returns (uint256[] memory) {
        return merchantInvoices[merchant];
    }

    function isInvoiceExpired(uint256 invoiceId) public view returns (bool) {
        Invoice storage invoice = invoices[invoiceId];
        require(invoice.id != 0, "Invoice does not exist");

        return block.timestamp >= invoice.expirationTime;
    }
}
