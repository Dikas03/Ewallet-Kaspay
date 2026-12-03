class UserModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final WalletModel? wallet;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.wallet,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'] ?? '',
      wallet: json['wallet'] != null ? WalletModel.fromJson(json['wallet']) : null,
    );
  }
}

class WalletModel {
  final int id;
  final String walletAddress;
  final double balance;
  final bool isActive;

  WalletModel({
    required this.id,
    required this.walletAddress,
    required this.balance,
    required this.isActive,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'],
      walletAddress: json['wallet_address'],
      balance: double.tryParse(json['balance'].toString()) ?? 0.0,
      isActive: json['is_active'] ?? true,
    );
  }
}

class TransactionModel {
  final int id;
  final String? senderName;
  final String? receiverName;
  final double amount;
  final String type;
  final String description;
  final String status;
  final String? transactionHash;
  final BlockModel? block;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    this.senderName,
    this.receiverName,
    required this.amount,
    required this.type,
    required this.description,
    required this.status,
    this.transactionHash,
    this.block,
    required this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'],
      senderName: json['sender']?['name'],
      receiverName: json['receiver']?['name'],
      amount: double.tryParse(json['amount'].toString()) ?? 0.0,
      type: json['type'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? '',
      transactionHash: json['transaction_hash'],
      block: json['block'] != null ? BlockModel.fromJson(json['block']) : null,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}

class BlockModel {
  final int id;
  final int index;
  final String timestamp;
  final String data;
  final String previousHash;
  final int nonce;
  final String hash;
  final bool isValid;

  BlockModel({
    required this.id,
    required this.index,
    required this.timestamp,
    required this.data,
    required this.previousHash,
    required this.nonce,
    required this.hash,
    required this.isValid,
  });

  factory BlockModel.fromJson(Map<String, dynamic> json) {
    return BlockModel(
      id: json['id'],
      index: json['index'],
      timestamp: json['timestamp'] ?? '',
      data: json['data'] ?? '{}',
      previousHash: json['previous_hash'] ?? '',
      nonce: json['nonce'] ?? 0,
      hash: json['hash'] ?? '',
      isValid: json['is_valid'] ?? true,
    );
  }
}
