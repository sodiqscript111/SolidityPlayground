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

    event InvoiceCreated(uint256 id, address merchant, uint256 cost);
    event InvoicePaid(uint256 id, address payer, uint256 amount);
    event InvoiceCancelled(uint256 id);
    event InvoiceStatusChecked(uint256 id, Status status);
    event InvoiceMerchantChecked(address merchant, uint256[] invoiceIds);

    mapping(uint256 => Invoice) public invoices;
    mapping(address => uint256[]) public merchantInvoices;

    uint256 private nextInvoiceId = 1;

    address public owner;
    uint256 public feePercent = 2; // 2%

    constructor() {
        owner = msg.sender;
    }

    function setFeepercent(uint256 newFeePercent) public {
        require(msg.sender == owner, "Only owner can set fee percent");
        require(newFeePercent <= 100, "Fee percent cannot exceed 100");
        feePercent = newFeePercent;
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

        merchantInvoices[msg.sender].push(invoiceId)

        emit InvoiceCreated(invoiceId, msg.sender, cost);
    }

    function payInvoice(uint256 invoiceId) public payable {
        Invoice storage invoice = invoices[invoiceId];

        require(invoice.id != 0, "Invoice does not exist");
        require(msg.sender != invoice.merchant, "Merchant cannot pay own invoice");
        require(invoice.status == Status.Pending, "Invoice is not pending");
        require(block.timestamp < invoice.expirationTime, "Invoice has expired");
        require(msg.value == invoice.cost, "Incorrect payment amount");

        invoice.payer = msg.sender;
        invoice.paidAt = block.timestamp;
        invoice.status = Status.Paid;

        uint256 fee = (invoice.cost * feePercent) / 100;
        uint256 merchantAmount = invoice.cost - fee;

        payable(owner).transfer(fee);
        payable(invoice.merchant).transfer(merchantAmount);

        emit InvoicePaid(invoiceId, msg.sender, msg.value);
    }

    function cancelInvoice(uint256 invoiceId) public {
        Invoice storage invoice = invoices[invoiceId];

        require(invoice.id != 0, "Invoice does not exist");
        require(block.timestamp < invoice.expirationTime, "Invoice has expired");
        require(invoice.merchant == msg.sender, "Only merchant can cancel");
        require(invoice.status == Status.Pending, "Invoice is not pending");

        invoice.status = Status.Cancelled;

        emit InvoiceCancelled(invoiceId);
    }
    function checkInvoiceStatus(uint256 invoiceId) public view returns (Status) {

    Invoice storage invoice = invoices[invoiceId];

    require(invoice.id != 0, "Invoice does not exist");

    return invoice.status;
    emit InvoiceStatusChecked(invoiceId, invoice.status);
}
    function getMerchantInvoices(address merchant) public view returns (uint256[] memory) {
        emit InvoiceStatusChecked(0, Status.Pending);
        return merchantInvoices[merchant];
    }

    function invoiceExpired(uint256 invoiceId) public view returns (bool) {
        Invoice storage invoice = invoices[invoiceId];

        require(invoice.id != 0, "Invoice does not exist");
        emit InvoiceStatusChecked(invoiceId, invoice.status);
        return block.timestamp >= invoice.expirationTime;
    }
}





