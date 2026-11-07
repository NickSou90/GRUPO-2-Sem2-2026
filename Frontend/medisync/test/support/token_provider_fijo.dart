import 'package:medisync/data/services/token_provider.dart';

class TokenProviderFijo implements TokenProvider {
  const TokenProviderFijo(this.token);

  final String token;

  @override
  Future<String?> obtenerToken() async => token;
}
