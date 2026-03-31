// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract CreateInvoiceERC20 {
    using SafeERC20 for IERC20;

    enum Status { Pending, Paid, Cancelled }

    struct Invoice {
        uint256 id;
        address merchant;
        address token;
        address payer;
        string description;
        uint256 cost;
        uint256 createdAt;
        uint256 expirationTime;
        uint256 paidAt;
        Status status;
    }

    struct InvoiceDetailsReturn {
        uint256 id;
        address merchant;
        address token;
        address payer;
        string description;
        uint256 cost;
        uint256 createdAt;
        uint256 expirationTime;
        uint256 paidAt;
        Status status;
    }

    event InvoiceCreated(
        uint256 id,
        address merchant,
        address token,
        uint256 cost
    );

    event InvoicePaid(
        uint256 id,
        address payer,
        address token,
        uint256 amount
    );

    event InvoiceCancelled(uint256 id);
    event FeePercentUpdated(uint256 newFeePercent);

    mapping(uint256 => Invoice) public invoices;
    mapping(address => uint256[]) public merchantInvoices;

    uint256 private nextInvoiceId = 1;

    address public owner;
    uint256 public feePercent = 2; // 2%

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can perform this action");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    function setFeePercent(uint256 newFeePercent) public onlyOwner {
        require(newFeePercent <= 20, "Fee too high");
        feePercent = newFeePercent;

        emit FeePercentUpdated(newFeePercent);
    }

    function createInvoice(
        string memory description,
        uint256 cost,
        uint256 duration,
        address tokenAddress
    ) public {
        require(cost > 0, "Cost must be greater than zero");
        require(bytes(description).length > 0, "Add a description");
        require(duration > 0, "Duration must be greater than zero");
        require(tokenAddress != address(0), "Invalid token address");

        uint256 invoiceId = nextInvoiceId;
        nextInvoiceId++;

        invoices[invoiceId] = Invoice({
            id: invoiceId,
            merchant: msg.sender,
            token: tokenAddress,
            payer: address(0),
            description: description,
            cost: cost,
            createdAt: block.timestamp,
            expirationTime: block.timestamp + duration,
            paidAt: 0,
            status: Status.Pending
        });

        merchantInvoices[msg.sender].push(invoiceId);

        emit InvoiceCreated(invoiceId, msg.sender, tokenAddress, cost);
    }

    function payInvoice(uint256 invoiceId) public {
        Invoice storage invoice = invoices[invoiceId];

        require(invoice.id != 0, "Invoice does not exist");
        require(msg.sender != invoice.merchant, "Merchant cannot pay own invoice");
        require(invoice.status == Status.Pending, "Invoice is not pending");
        require(block.timestamp < invoice.expirationTime, "Invoice has expired");

        uint256 fee = (invoice.cost * feePercent) / 100;
        uint256 merchantAmount = invoice.cost - fee;

        IERC20 paymentToken = IERC20(invoice.token);

        paymentToken.safeTransferFrom(msg.sender, address(this), invoice.cost);
        paymentToken.safeTransfer(owner, fee);
        paymentToken.safeTransfer(invoice.merchant, merchantAmount);

        invoice.payer = msg.sender;
        invoice.paidAt = block.timestamp;
        invoice.status = Status.Paid;

        emit InvoicePaid(invoiceId, msg.sender, invoice.token, invoice.cost);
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

    function getMerchantInvoices(address merchant)
    public
    view
    returns (uint256[] memory)
    {
        return merchantInvoices[merchant];
    }

    function isInvoiceExpired(uint256 invoiceId) public view returns (bool) {
        Invoice storage invoice = invoices[invoiceId];
        require(invoice.id != 0, "Invoice does not exist");

        return block.timestamp >= invoice.expirationTime;
    }

    function getInvoiceDetails(uint256 invoiceId)
    public
    view
    returns (InvoiceDetailsReturn memory)
    {
        Invoice storage invoice = invoices[invoiceId];
        require(invoice.id != 0, "Invoice does not exist");

        return InvoiceDetailsReturn({
            id: invoice.id,
            merchant: invoice.merchant,
            token: invoice.token,
            payer: invoice.payer,
            description: invoice.description,
            cost: invoice.cost,
            createdAt: invoice.createdAt,
            expirationTime: invoice.expirationTime,
            paidAt: invoice.paidAt,
            status: invoice.status
        });
    }
}



// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
contract Escrow {
    using SafeERC20 for IERC20;

    enum Status {
        Pending,
        Funded,
        Released,
        Refunded,
        Cancelled
    }

    struct EscrowItem {
        uint256 id;
        address buyer;
        address seller;
        address token;
        uint256 amount;
        Status status;
        uint256 createdAt;
        uint256 expirationTime;
    }

    mapping(uint256 => EscrowItem) public escrows;

    uint256 private nextEscrowId = 1;
    address public owner;

    event EscrowCreated(
        uint256 id,
        address buyer,
        address seller,
        address token,
        uint256 amount
    );

    event EscrowFunded(uint256 id, address buyer, uint256 amount);
    event EscrowReleased(uint256 id, address seller, uint256 amount);
    event EscrowRefunded(uint256 id, address buyer, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can perform this action");
        _;
    }

    modifier onlyBuyer(uint256 escrowId) {
        require(escrows[escrowId].buyer == msg.sender, "Only buyer can perform this action");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    function createEscrow(
        address buyer,
        address seller,
        address token,
        uint256 amount,
        uint256 duration
    ) public onlyOwner {
        require(token != address(0), "Invalid token address");
        require(buyer != address(0), "Invalid buyer address");
        require(seller != address(0), "Invalid seller address");
        require(amount > 0, "Amount must be greater than zero");
        require(duration > 0, "Duration must be greater than zero");

        uint256 escrowId = nextEscrowId;
        nextEscrowId++;

        escrows[escrowId] = EscrowItem({
            id: escrowId,
            buyer: buyer,
            seller: seller,
            token: token,
            amount: amount,
            status: Status.Pending,
            createdAt: block.timestamp,
            expirationTime: block.timestamp + duration
        });

        emit EscrowCreated(escrowId, buyer, seller, token, amount);
    }

    function fundEscrow(uint256 escrowId) public onlyBuyer(escrowId) {
        EscrowItem storage escrow = escrows[escrowId];

        require(escrow.id != 0, "Escrow does not exist");
        require(escrow.status == Status.Pending, "Escrow is not pending");
        require(block.timestamp < escrow.expirationTime, "Escrow has expired");

        IERC20(escrow.token).safeTransferFrom(
            msg.sender,
            address(this),
            escrow.amount
        );

        escrow.status = Status.Funded;

        emit EscrowFunded(escrowId, msg.sender, escrow.amount);
    }

    function releaseEscrow(uint256 escrowId) public onlyBuyer(escrowId) {
        EscrowItem storage escrow = escrows[escrowId];

        require(escrow.id != 0, "Escrow does not exist");
        require(escrow.status == Status.Funded, "Escrow is not funded");

        IERC20(escrow.token).safeTransfer(escrow.seller, escrow.amount);
        escrow.status = Status.Released;

        emit EscrowReleased(escrowId, escrow.seller, escrow.amount);
    }

    function refundEscrow(uint256 escrowId) public onlyBuyer(escrowId) {
        EscrowItem storage escrow = escrows[escrowId];

        require(escrow.id != 0, "Escrow does not exist");
        require(escrow.status == Status.Funded, "Escrow is not funded");
        require(block.timestamp >= escrow.expirationTime, "Escrow has not expired");

        IERC20(escrow.token).safeTransfer(escrow.buyer, escrow.amount);
        escrow.status = Status.Refunded;

        emit EscrowRefunded(escrowId, escrow.buyer, escrow.amount);
    }
}
