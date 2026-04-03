class DadosEmpresa {
  final String nomeEmpresa;
  final String cnpj;
  final String telefone;
  final String email;
  final String endereco;

  const DadosEmpresa({
    this.nomeEmpresa = '',
    this.cnpj = '',
    this.telefone = '',
    this.email = '',
    this.endereco = '',
  });

  bool get temAlgumDado =>
      nomeEmpresa.trim().isNotEmpty ||
      cnpj.trim().isNotEmpty ||
      telefone.trim().isNotEmpty ||
      email.trim().isNotEmpty ||
      endereco.trim().isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'nomeEmpresa': nomeEmpresa,
      'cnpj': cnpj,
      'telefone': telefone,
      'email': email,
      'endereco': endereco,
    };
  }

  factory DadosEmpresa.fromMap(Map<String, dynamic> map) {
    return DadosEmpresa(
      nomeEmpresa: map['nomeEmpresa'] ?? '',
      cnpj: map['cnpj'] ?? '',
      telefone: map['telefone'] ?? '',
      email: map['email'] ?? '',
      endereco: map['endereco'] ?? '',
    );
  }

  DadosEmpresa copyWith({
    String? nomeEmpresa,
    String? cnpj,
    String? telefone,
    String? email,
    String? endereco,
  }) {
    return DadosEmpresa(
      nomeEmpresa: nomeEmpresa ?? this.nomeEmpresa,
      cnpj: cnpj ?? this.cnpj,
      telefone: telefone ?? this.telefone,
      email: email ?? this.email,
      endereco: endereco ?? this.endereco,
    );
  }
}
