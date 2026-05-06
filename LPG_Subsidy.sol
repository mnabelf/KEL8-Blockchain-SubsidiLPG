// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.8.2 <0.9.0;

contract LPGSubsidy {
    // 1. Variabel Global (State Variables)
    address public owner; // Menyimpan alamat pemerintah/kementerian (administrator)

    // 2. Definisi Entitas (Structs)
    struct Beneficiary {
        string userCategory; // "RumahTangga" atau "UsahaMikro"
        uint256 quotaBalance; // Sisa kuota subsidi
        bool isActive; // Status keaktifan akun
    }

    struct Merchant {
        string locationZone; // Kode zona pangkalan
        uint256 tokenBalance; // Jumlah token yang berhasil dikumpulkan dari warga
        bool isWhitelisted; // Status izin pangkalan
    }

    // 3. Penyimpanan Relasional (Mappings)
    mapping(bytes32 => address) public nikToWallet; // Mengikat hash KTP ke alamat dompet warga
    mapping(address => Beneficiary) public beneficiaries; // Data detail penerima subsidi
    mapping(address => Merchant) public merchants; // Data detail pangkalan

    // 4. Inisialisasi Kontrak (Constructor)
    constructor() {
        owner = msg.sender; // Saat kontrak di-deploy, alamat pendepoloy otomatis jadi 'owner'
    }

    // 5. Pembatasan Akses (Modifiers)
    modifier onlyOwner() {
        require(msg.sender == owner, "Akses ditolak: Bukan Administrator");
        _; // Melanjutkan eksekusi fungsi jika syarat terpenuhi
    }

    // 6. Pencatatan Jejak Audit (Events)
    event BeneficiaryRegistered(address indexed wallet, string category);
    event QuotaAllocated(address indexed wallet, uint256 amount);
    event MerchantRegistered(address indexed merchantWallet, string zone);
    event PurchaseExecuted(address indexed buyer, address indexed merchant, uint256 quantity);
    event ReimbursementClaimed(address indexed merchant, uint256 amount);

    // 7. Fungsi 1: Pendaftaran Penerima Subsidi
    function registerBeneficiary(bytes32 _nikHash, string memory _category, address _wallet) public onlyOwner {
        require(nikToWallet[_nikHash] == address(0), "NIK sudah terdaftar");
        require(!beneficiaries[_wallet].isActive, "Dompet sudah digunakan");

        nikToWallet[_nikHash] = _wallet;
        beneficiaries[_wallet] = Beneficiary({
            userCategory: _category,
            quotaBalance: 0,
            isActive: true
        });

        emit BeneficiaryRegistered(_wallet, _category);
    }

    // 8. Fungsi 2: Alokasi Kuota Bulanan
    function allocateMonthlyQuota(address _wallet, uint256 _amount) public onlyOwner {
        require(beneficiaries[_wallet].isActive, "Penerima tidak aktif atau tidak valid");
        
        beneficiaries[_wallet].quotaBalance += _amount;
        
        emit QuotaAllocated(_wallet, _amount);
    }

    // 9. Fungsi 3: Pendaftaran Pangkalan Resmi
    function registerMerchant(address _merchantWallet, string memory _zone) public onlyOwner {
        require(!merchants[_merchantWallet].isWhitelisted, "Pangkalan sudah terdaftar");

        merchants[_merchantWallet] = Merchant({
            locationZone: _zone,
            tokenBalance: 0,
            isWhitelisted: true
        });

        emit MerchantRegistered(_merchantWallet, _zone);
    }

    // 10. Fungsi 4: Eksekusi Pembelian Bersubsidi
    function processSubsidizedPurchase(address _merchantWallet, uint256 _quantity) public {
        require(beneficiaries[msg.sender].isActive, "Anda bukan penerima subsidi aktif");
        require(merchants[_merchantWallet].isWhitelisted, "Pangkalan tidak resmi");
        require(beneficiaries[msg.sender].quotaBalance >= _quantity, "Kuota tidak mencukupi");

        // Proses mutasi state (pemindahan kuota/token)
        beneficiaries[msg.sender].quotaBalance -= _quantity;
        merchants[_merchantWallet].tokenBalance += _quantity;

        emit PurchaseExecuted(msg.sender, _merchantWallet, _quantity);
    }

    // 11. Fungsi 5: Klaim Penggantian Dana (Rekonsiliasi)
    function claimSubsidyReimbursement(uint256 _claimAmount) public {
        require(merchants[msg.sender].isWhitelisted, "Hanya pangkalan resmi yang bisa klaim");
        require(merchants[msg.sender].tokenBalance >= _claimAmount, "Saldo token tidak mencukupi");

        // Mekanisme Burn: Mengurangi token dari sistem untuk mencegah Double Spending
        merchants[msg.sender].tokenBalance -= _claimAmount;

        emit ReimbursementClaimed(msg.sender, _claimAmount);
    }
}